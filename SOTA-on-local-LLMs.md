This page serves as an overview and brief state of the art of currently available open source language models. It will cover possible applications of open source LLMs within the project, overview of major current families of open source LLMs and approaches to fine-tuning of LLMs.

# Applications

The first versions of the chatbot agent developed in the project are based on the OpenAI models. Specifically, it used GPT-4o as the driving LLM that interprets the question, handles tool calls and processes responses to deliver a final answer. There are a few different ways in which other language models can be incorporated into this process.

## LLM as Primary Agent

The most obvious approach is to replace the OpenAI models with a locally hosted open source model. This is the best way to ensure oversight over data usage throughout the whole process. This kind of application would require a comparably powerful model that can work with large context windows and supports intricate tool use. This means the only models worth considering are **chat and instruct focused LLMs that run on a cluster of powerful GPUs**. Only a few of the open source models fit these criteria but they do exist and are available.

Application of fine-tuning to models of this size is also beyond the scope of our project as the resource, time and data requirements are quite high. It is a long term possibility to create a cim-specialized LLM that loses some of its general chat and instruct capabilities but specializes in the domain.

## LLM as Planner

**Reasoner models** are quite popular nowadays and they exhibit some impressive abilities. Unfortunately, they are all either incapable or inferior at actual tool use so their current versions are unsuitable for the role of primary agent. They could, however, serve as a planner tool that breaks down the question into steps and instructs _how_ to use the tools to best effect, leaving the primary agent to only carry out the plan.

The effectiveness of such a tool is yet untested for our use case but it might be very valuable for truly complex multi-step queries. Still, there is much uncertainty and it is an improvement to consider in the long term.

## SLM as a Specialized Tool

There is also the option of deploying a powerful specialized tool based on a fine-tuned Small Language Model (SLM). The advantage here is that proper fine-tuning of an SLM can produce a model with narrowly specialized knowledge that surpasses any LLM in its specialty. We have explored training a model for writing complex SPARQL queries over a specific version of the ontology but that is not the only possible application. Still, each unique field would require a separate SLM be trained for a specific task.

# Notable Families of Open Source LLMs

Recommending a specific model is a challenge. For one, each of the major "families" of models release one or two new versions per year
but also new models appear frequently. More importantly, understanding which of the currently available models is "best" in general is nearly impossible.
![image](https://github.com/user-attachments/assets/e03cf9f1-07d8-4bcc-98ad-7bb64c1dc704)
The Open LLM Leaderboard used to be the universally accepted place for an unbiased comparison of baseline models. It was, however, discontinued several months ago due to a determination that a general ranking, even across multiple custom actively-maintained datasets, is not possible or useful.

A tentative successor is available in [UGI Leaderboard](https://huggingface.co/spaces/DontPlanToEnd/UGI-Leaderboard) although it is not nearly
as widely adopted, doesn't have complete coverage of models and the different metrics produce significantly different ranking.

![image](https://github.com/user-attachments/assets/c7216c98-3ab4-4c34-9f71-d1cd78c6b14a)

Still, we use such sources to determine which models are worth considering. 

Unsurprisingly, model size is crucial with proper LLMs outperforming SLMs across the board. Very broadly language models vary in size from 60M to over 1T parameters (almost five orders of magnitude). As a very broad rule of thumb anything below 3B parameters needs to be fine-tuned for any application, 7-20B parameters produce competent small language models that can do small clearly defined tasks reasonably well but need fine-tuning to outperform LLMs over the same tasks, and the flagship models have over 400B parameters.

## DeepSeek

https://huggingface.co/deepseek-ai

## Mistral

https://huggingface.co/mistralai

## QWEN

https://huggingface.co/Qwen

## Other


### MiniMax

https://huggingface.co/MiniMaxAI

### Llama

https://huggingface.co/meta-llama

### Microsoft Phi

https://huggingface.co/microsoft

### IBM Granite

https://huggingface.co/ibm-granite

# Fine-tuning

# Summary