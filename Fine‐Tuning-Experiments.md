# Local LLM fine-tuning

This task focuses on the research and development of a fine-tuned open-source model. The main goal is to find a methodology that enables efficient fine-tuning of an open-source model to achieve performance comparable to that of state-of-the-art closed-source models. We tried two main methodologies. The first was supervised fine-tuning (SFT), which consists of training examples consisting of prompts/tasks and completions/answers. The model is trained on minimizing the cross-entropy loss of the log probabilities of each token. Minimizing the cross-entropy loss is equivalent to maximizing the likelihood of generating the response given in the training data. Supervised fine-tuning is the least resource-intensive way of fine-tuning a model, which is the reason why we chose it as a first approach. The second approach we experimented with was Reinforcement Learning with Verifiable Rewards (RLVR) this approach generally consists of training data consisting of prompts and a function that can evaluate how good the answer of a prompt is. The algorithm we used was GSPO due to its stability, performance, and mathematical accuracy. The way that the training process works with GSPO is as follows: a batch of prompts is given to the model, the model generates n completions for each prompt, after that, each completion is scored, and the model's weights are changed so that for each prompt model is more likely to generate the responses that got higher reward and less likely to generate the prompts that got lower rewards. RLVR is much more intensive than SFT and much more unstable. The benefits of RLVR are that the training data required is orders of magnitude less than SFT, and no answers are needed for RLVR, only a function that can score the answer (the function doesn't need to be differentiable). Also, RLVR allows the model to find how to solve the task on its own, rather than constraining the model to a specific style or methodology of solving the task.

## SFT Data Setup

For training data, we used the training set of the KDQA dataset generated for Statnett. For SFT, we can't just give the model the prompt and generated steps, as the model needs to learn to first do an IRI discovery step, then, after that, a SPARQL step. For that reason, the dataset was structured as a sequence of steps:

1. Prompt
2. IRI discovery tool call
3. IRI discovery tool output
4. SPARQL tool call
5. SPARQL tool output
6. Final answer

We generated the tool outputs by calling the tools, and for the final answer, we fed the first 5 steps into GPT-5.1 to generate the answers. The reason why it's important to also feed the answers is that otherwise the model might forget how to generate the stop generation token and might end up in an infinite sequence of generation after the SPAQL tool call.

## SFT Hyperparameters

Since we have only a single A100 GPU available for us to be able to fine-tune Qwen3-Coder-30B-A3B-Instruct, we used QLoRA fine-tuning. QLoRA fine-tuning is the process of quantizing the model, in our case, we quantized the model to INT4 and fine-tuned only the LoRA adapter. The adapters' parameters are 421,920,768, or only 1.36% of the parameters of the model. Allowing us to fine-tune the model on a single A100 GPU.

The hyperparameters were:

The model is loaded in 4-bit quantization. LoRA adapters are applied with rank r 8, LoRA alpha 8, LoRA dropout 0, and no bias, targeting all major linear layers: query, key, and value and output projections in the attention layers, and gate, up and down projection the positionwise Multilayer Perceptron (MLP) layers, and no embedding layers or Softmax layers. Gradient checkpointing is enabled in Unsloth's optimized mode. The random seed is set to 42. Training is performed only on completions, masking everything except assistant turns, so the loss is computed only on model responses. The optimizer is set to AdamW 8bit with weight decay of 0.1, beta1 0.9, beta2 0.999, and epsilon 1e-8. The maximum sequence length is set to 90,112 tokens, with dataset preprocessing parallelized across 32 workers. The effective batch size is 32 (per-device train batch size of 1 with 32 gradient accumulation steps), and the evaluation batch size is 1. Training runs for 4 epochs with a learning rate of 2e-4, a cosine learning rate scheduler, and 10 warmup steps.

## RLVR Data Setup

For RLVR, we again used the training set of the KDQA dataset generated for Statnett. Since RLVR doesn't need completions, we used only the prompts and the outputs to the SPARQL step. The SPARQL steps were evaluated by the graphrag-eval library SPARQL evaluation step. Due to the fact that we didn't have enough compute to fill the full ontology in the prompt, we only provided the exact ontology subset the model needs to solve the task.

## RLVR Hyperparameters

Due to the compute requirements of RLVR, we fine-tuned Qwen2.5-14B-Instruct.

The model is loaded in 4-bit quantization. LoRA adapters are applied with rank r 16, LoRA alpha 16, LoRA dropout 0, and no bias, targeting all major linear layers: query, key, and value and output projections in the attention layers, and gate, up and down projection the positionwise Multilayer Perceptron (MLP) layers, and no embedding layers or Softmax layers. Gradient checkpointing is enabled in Unsloth's optimized mode. The random seed is set to 42. Training is performed only on completions, masking everything except assistant turns, so the loss is computed only on model responses. The optimizer is set to paged AdamW 8bit with weight decay of 0.1, beta1 0.9, beta2 0.99, and epsilon 1e-8. Max grad norm was set to 0.1 to stabilize the training. The maximum sequence length is set to 22256 tokens, with dataset preprocessing parallelized across 32 workers. The effective batch size is 1 with no gradient accumulation steps, and the evaluation batch size is 1. Learning rate of 5e-7, a constant learning rate scheduler, and 10 warmup steps. The RLVR algorithm used was GSPO. The KLDivergence was set to 0.01 to provide more stability in the training process, and the rollouts per group (i.e., how many completions per prompt are generated) were set to 8. Additionally, to reduce the training memory required, we set the logprob calculation chunk size to 8.

## Experiments and Results

The SFT results are shown below. The results demonstrate that the model becomes much faster, but the performance drops significantly. Even after 4 epochs of training, the model's performance is lower than the starting performance. The reason for why this happens is that the model is trained to do the IRI discovery step, then based on the output, to do the SPARQL step, and based on the output of the SPARQL step, to write the answer. This disrupts the natural model behaviour. The natural model behaviour is first, the model does as many IRI discovery steps as it thinks it needs, not just one, and before each IRI discovery step, the model performs a chain-of-thought reasoning. After that, the same is done for the SPARQL step; the model first does chain-of-thought reasoning before each SPARQL tool call and does as many SPARQL tool calls as it thinks it needs. We don't train the model on chain-of-thought reasoning steps because we don't have such training data. Ultimately, removing the chain-of-thought reasoning before a tool call and teaching the model to do only a single IRI and SPARQL step instead of as many iterations as necessary makes the model 5 times faster but drops the model's performance.

| Model | Macro F1 | Micro F1 | Time in seconds | Questions version |
|---|---|---|---|---|
| Qwen3-Coder-30B-A3B-InstructLocal evaluation | 0.62 | 0.62 | 29 | M3 |
| Qwen3-Coder-30B-A3B-Instruct + 165 training steps (1 epoch) | 0.43 | 0.37 | 5.4 | M3 |
| Qwen3-Coder-30B-A3B-Instruct + 660 training steps (4 epochs) | 0.53 | 0.5 | 6.4 | M3 |

We considered distilling ChatGPT so that the model's behaviour is not as disrupted, but the generation of the training data would cost over 10000 USD, so we dropped the idea at least for this stage of the project.

The results for RLVR are shown below. The evaluation was done on the newer and more difficult M5 templates. Since we could only fine-tune the model on the ontology subsets, we evaluated the Qwen3-Coder-30B-A3B-Instruct model how it behaves with the full ontology and with the exact subsets, and we see that the performance is generally the same, so the fine-tuning on subsets should give us a good idea of how the fine-tuning on the full ontology will perform. The results we see are that the model Qwen2.5-14B-Instruct almost doubles after only one epoch of training. This is very promising, as with RLVR and algorithms like GSPO, the better the model becomes, the faster it improves, and the slowdown of performance is expected to be seen at around 80-90% accuracy. The reason for this is that during training for each prompt, the model has to generate at least one correct and one incorrect response, otherwise all rewards will be the same, which will result in the gradients being 0, and the training step is skipped. If the model is very bad, it generates mostly 0 rewards, and almost no training happens. On the contrary, if the model is very good and never makes mistakes again, no training happens, but that is obviously a nicer "problem" to have. Unfortunately, while the model's performance doubled, the speed of the model halved. This is because the model learned to be more resilient to find the answer, and the model learned to generate longer chains-of-thought reasoning steps before making a tool call. We tried to run more epochs, but ran into stability and slowdown issues. This demonstrates that we still haven't found stable enough parameters to train the model and that maybe a speed reward is also necessary.

| Model | Macro F1 | Micro F1 | Time in seconds | Questions version |
|---|---|---|---|---|
| Qwen3-Coder-30B-A3B-Instruct | 0.54 | 0.54 | 28 | M5 |
| Qwen3-Coder-30B-A3B-Instruct + exact ontology subset | 0.54 | 0.57 | 8 | M5 |
| Qwen2.5-14B-Instruct + exact ontology subset | 0.24 | 0.27 | 17 | M5 |
| Qwen2.5-14B-Instruct + exact ontology subset + RL (1 epoch) | 0.49 | 0.46 | 29 | M5 |
## Ablation Study

To try to figure out where the issue with stability comes from we tried an ablation study where we added speed reward so that the model is rewarded for completing questions quicker and we also reduced the learning rate to 3e-7 to help with the stability. The results are shown below.

| Model | Macro F1 | Micro F1 | Secs | Questions |
|-------|----------|----------|------|-----------|
| Qwen2.5-14B-Instruct | 0.24 | 0.27 | 17 | M5 |
| Qwen2.5-14B-Instruct + RL lr=5e-7  (1 epoch)  | 0.49 | 0.46 | 29 | M5 |
| Qwen2.5-14B-Instruct + RL lr=3e-7 (1 epochs) + speed reward | 0.28 | 0.29 | 16 | M5 |
| Qwen2.5-14B-Instruct + RL lr=3e-7 (1.4 epochs) + speed reward | 0.36 | 0.37 | 18 | M5 |
| Qwen2.5-14B-Instruct + RL lr=3e-7 (1.65 epochs) + speed reward | 0.35 | 0.34 | 23 | M5 |

We stopped the training after 1.65 epochs as the model's training slowed down significantly. What we also see is that at the end, the model's performance drops slightly. The drop is too small to draw a conclusive conclusion but it suggests that the issue is with the stability of the training parameters. Due to the fact that decreasing the learning rate just slowed down when the stability issues occur, we suggest that the issue is not numerical and step size parameters, such as the learning rate, that have inappropriate values. The issue we believe is that the model is allowed to diverge too far from its original trajectory. For this reason, we suggest that for future development, KL divergence should be increased to force the model to stay more in line with its initial state.