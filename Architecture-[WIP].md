This page describes the high-level architecture and infrastructure for Statnett's Talk2PowerSystem https://github.com/statnett/Talk2PowerSystem.

## Overview

The Talk2PowerSystem provides a solution for performing power system analysis by building complex queries from a natural language input and retrieving CIM-based power system models and data using these queries.

The system exposes a chatbot API with a user interface where power system engineers and other stakeholders can converse with the system by simply asking questions and analyzing the responses. To accomplish this, the chatbot is powered by a Large Language Model which is integrated via a lang chain with other components of the system, including GraphDB, OpenAI GPT and with external systems that can enrich the responses, such as Cognite timeseries. 

The chatbot and the LLM are responsible for generating and executing the queries, making them a crucial part of the Talk2PowerSystem.

The high-level goals of the system are:

* Generate complex queries for complex power system models
* Provide reliable and transparent answers
* Integrate with additional systems for enriching the capabilities of the LLM and the quality of the answers

The key technologies used in the project are:

* [OpenAI GPT](https://openai.com/chatgpt/overview/) - Large language model used to generate natural language responses based on RDF and other structured or unstructured data
* [LangChain](https://www.langchain.com/) - Framework for orchestration of LLM services, tools, memory and other external systems
* [Azure AKS](https://azure.microsoft.com/en-us/products/kubernetes-service) - Managed Kubernetes by Azure, providing infrastructure and automation for the Talk2PowerSystem services

The following GitHub repositories are part of the Talk2PowerSystem project:

* https://github.com/statnett/Talk2PowerSystem - Main project repository that outlines the purpose of Talk2PowerSystem, the architecture and used datasets
* https://github.com/statnett/Talk2PowerSystem_LLM - Repository for the chatbot's backend service and its LLM integrations via LangChain
* https://github.com/statnett/Talk2PowerSystem_UI - Frontend application enabling users to interact with the Talk2PowerSystem through a conversational interface