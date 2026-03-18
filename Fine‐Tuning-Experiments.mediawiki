
# SFT Results

Results of Supervised Fine-Tuning (SFT) experiments performed on the `Qwen3-Coder-30B-A3B-Instruct-FP8` model. The performance was evaluated at different stages of the fine-tuning process, measuring Macro F1, Micro F1, and the time taken for evaluation.

## Experiment Data

The following table presents the results from the different evaluation runs on M3 questions:

| Model & Evaluation Stage | Macro F1 | Micro F1 | Time (units not specified) |
| :--- | :--- | :--- | :--- |
| **Qwen3-Coder-30B-A3B-Instruct-FP8** (Local evaluation) | 0.62 | 0.62 | 29 |
| Local evaluation + 57 training steps | 0.39 | 0.33 | 5.5 |
| Local evaluation + 165 training steps (1 epoch) | 0.43 | 0.37 | 5.4 |
| Local evaluation + 660 training steps (4 epochs) | 0.53 | 0.50 | 6.4 |

---

## Key Observations

*   **Initial Performance:** The baseline evaluation of the pre-trained `Qwen3-Coder-30B-A3B-Instruct-FP8` model shows the highest performance, with both Macro F1 and Micro F1 scores at **0.62**. This initial evaluation also took the longest time (29 units).
*   **Early Fine-Tuning Impact:** After just 57 training steps, there was a significant drop in performance, with the Macro F1 score decreasing to 0.39 and the Micro F1 to 0.33.
*   **Performance Recovery:** As training progressed, the model's performance began to recover.
    *   After one full epoch (165 steps), the scores improved slightly to a Macro F1 of 0.43 and a Micro F1 of 0.37.
    *   By the end of four epochs (660 steps), the model showed considerable improvement, reaching a Macro F1 of 0.53 and a Micro F1 of 0.50.
*   **Evaluation Time:** The evaluation time for the fine-tuned models was significantly lower than the baseline evaluation, remaining relatively consistent between 5.4 and 6.4 units.

When analyzing the model's behaviour, what we found is that after the fine-tuning, the model lost its resilience. Before the fine-tuning, some of the steps that the model tried to do, like iri discovery or SPARQL queries, the model tried multiple times to get it right. Due to the nature of fine-tuning, the model is trained to due a iri discovery step and after that to directly do a SPARQL query, so the model stops retrying if a step fails and continues with the next step. This is why the model lost its resilience. This makes the model much faster, but the overall performance is lower. 


Of course. Here is a report summarizing the fine-tuning experiments based on the data you provided.

---


# Reinforcement Learning (RL) Fine-tuning Results

The following table presents the results of the different models and configurations tested on M5 questions:

| Model | Macro F1 | Micro F1 | Time | Time out | Rec limit hit | Context limit hit |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| Qwen3-Coder-30B-A3B-Instruct-FP8 Local evaluation | 0.54 | 0.54 | 28 | 1 | 46 | 0 |
| Qwen3-Coder-30B-A3B-Instruct-FP8 Local evaluation + exact ontology subset | 0.54 | 0.57 | 8 | 0 | 4 | 0 |
| Qwen2.5-14B-Instruct Local evaluation + exact ontology subset | 0.24 | 0.27 | 17 | 2 | 11 | 0 |
| Qwen2.5-14B-Instruct Local evaluation + exact ontology subset + RL (0.2 epochs) | 0.29 | 0.30 | 10 | 9 | 9 | 0 |
| Qwen2.5-14B-Instruct Local evaluation + exact ontology subset + RL (1 epoch) | 0.49 | 0.46 | 29 | 5 | 8 | 3 |
| Qwen2.5-14B-Instruct Local evaluation + exact ontology subset + RL + speed reward (1 epoch) | 0.37 | 0.34 | 20 | 5 | 14 | 0 |

## Key Observations

### Qwen2.5-14B Model:
*   The `Qwen2.5-14B` model, when trained with the "exact ontology subset," started with lower F1 scores (0.24 Macro, 0.27 Micro).
*   Applying Reinforcement Learning (RL) showed a clear trend: increasing the training epochs from 0.2 to 1.0 substantially boosted the F1 scores. The Macro F1 jumped from 0.29 to **0.49**, and the Micro F1 went from 0.30 to **0.46**.
*   However, this improvement came at the cost of increased processing time (from 10 to 29) and the introduction of "Context limit hit" errors.
*   Adding a "speed reward" to the RL process for 1 epoch resulted in lower F1 scores (0.37 Macro, 0.34 Micro) compared to the standard 1-epoch RL training, but it did reduce the processing time from 29 to 20.


The main issue we see with RL is that as the model becomes more resilient, it slows down. Adding a speed reward helps to a significant extent, but it also drops the performance. The drop in performance with speed reward is probably also because a stricter reward was set. The strict reward means that even if the model writes the correct query, but the final answer it writes is not good, the model gets a reward of 0. This was done so that a partially correct answer that is fast couldn't get a bigger reward than a fully correct answer that is slower.  This reduces the number of training steps that the model does during training, due to the fact that if all trajectories in a group get the same reward, we can't train on that group.

Due to the nature of fine-tuning with RL, the first 1% of accuracy is the hardest to get, and the model should improve faster as the accuracy increases. The time when we should start to see a slowdown is after the model surpasses 75% accuracy. This assumption stays true if the difficulty of the questions grows linearly.
