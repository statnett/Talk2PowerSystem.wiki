# Evaluation iteration #2 (M3, September 2025)

This evaluation is based on the second major version of the automatically generated KGQA dataset as described [here](https://github.com/statnett/Talk2PowerSystem/wiki/KGQA-Corpus-Generation). The second version of the dataset contains a much fuller coverage of the extended ontology and asks questions about 107 classes of objects in the graph. It contains over 1600 templates and 5600 unique questions. For practical limitations, the evaluation was carried out over 100 randomly selected templates (i.e. ~6% of the full dataset) split into a dev and test set.

So the dataset is split in the following way:
- 1500+ templates and 5300 questions for the train split (used for the dynamic n-shot tool)
- 50 templates and 190 questions for the dev split (used for error analysis and iterative improvement of the agent)
- 50 templates and 180 questions for the test split (used to independently measure improvements in agent performance)

The experimental setups considered is a combination of the following:
- Model used with gpt-4.0, gpt-4.1 and gpt-5.0 as possible options
- System version, mostly focused on comparing the effectiveness of the dynamic n-shot learning tool

## Results

As mentioned, evaluation was carried out over the dev and test splits. Results are presented independently for the two splits.

Below the table summarizes the results from the evaluations:

| System         | Model     | Micro (Dev) | Macro (Dev) | Tokens (Dev) | Time (Dev) |
|:---------------|----------:|------------:|------------:|-------------:|-----------:|
| M3, no n-shot  | gpt-4.0   |  0.4105     |  0.4310     | 225876.5     |   34.67    |
| M3, no n-shot  | gpt-4.1   |  0.5210     |  0.5406     | 250740.4     |   64.11    |
| M3 with n-shot | gpt-4.0   |  0.7526     |  0.7690     | 339039.8     |   50.25    |  
| M3 with n-shot | gpt-4.1   |  0.7053     |  0.7133     | 307488.3     |   280.97   |
| GDB TTYG (Base)| gpt-4.0   |             |             |              |            |
| GDB TTYG (M3)  | gpt-4.1   |             |             |              |            |

The columns are:
- **System**: Shows what underlying version of the agent is used. 
    - *M3* means the project developed chatbot with fully developed instructions
    - *n-shot* is the use of the dynamic n-shot learning tool which gives example queries to the agent on request. It is a custom tool developed for our project and not available in GDB TTYG.
    - *GDB TTYG (Base)* emulates the capabilities of the chatbot at the start of the project i.e. the demo presented at the launch.
    - *GDB TTYG (M3)* uses the GDB TTYG development but with the instructions and new tools incorporated in GDB over the last nine months.
and optimized ontology as available at the end of Milestone 3.
- **Model**: Currently, experiments are using gpt-4.0 and gpt-4.1 with an eye towards also testing the performance of gpt-5.0 (currently blocked
by rate limits of the deployed model).
- **Micro (Dev)**: The Micro Mean Answer Score over the dev set
- **Macro (Dev)**: The Macro Mean Answer Score over the dev set
- **Tokens (Dev)**: The mean token usage per question over the dev set
- **Time (Dev)**: The mean time spent to answer a question over the dev set

| System         | Model     | Micro (Test) | Macro (Test) | Tokens (Test) | Time (Test) |
|:---------------|----------:|-------------:|-------------:|--------------:|------------:|
| M3, no n-shot  | gpt-4.0   |  0.4444      |  0.4433      | 229390.7      |     35.36   |
| M3, no n-shot  | gpt-4.1   |  0.5111      |  0.5320      | 235645.6      |     61.06   |
| M3 with n-shot | gpt-4.0   |  0.6500      |  0.7190      | 330016.5      |     49.22   |
| M3 with n-shot | gpt-4.1   |  0.6611      |  0.6820      | 308537.0      |     360.65  |
| GDB TTYG (Base)| gpt-4.0   |              |              |               |             |
| GDB TTYG (M3)  | gpt-4.1   |              |              |               |             |

Columns in this second table are the same as over the first, except the numbers are calculated over the 50 templates/180 questions in the test set
rather than the 50 templates/190 questions in the dev set.

### Summary/Analysis

The best performing system of the currently tested is an agent using the latest instructions and ontology, using gpt-4.1 and with access to the dynamic n-shot learning tool providing SPARQL examples. We can expect this agent to provide fully accurate answer to about 70% of questions similar to our automatically generated KGQA corpus. The cause for the other 30% is not necessarily failure of the agent but a more detailed breakdown is available in the next section on Error Analysis. But we can discuss the major factors contributing to the performance of the different agents.

To see the effect of the improved instructions and ontology over the course of the project, we compare the GDB TTYG (Base) model to the gpt-4.0 agent with no n-shot. As mentioned earlier, the baseline provided here is not a perfect match to the demo shown at the project launch but it is the closest approximation with model and API drift.

To see the effect of model, we compare gpt-4.0 with gpt-4.1. While gpt-4.1 is a more expensive model and should outperform gpt-4.0 handily, gpt-4.0 is actually faster most of the time and with the addition of reliable n-shot learning at query time the difference between models is almost removed.

The biggest effect is by the dynamic n-shot learning tool loaded with over 5000 sample question-SPARQL query pairs. At the cost of increased token usage (20-50% depending on the situation) and somewhat slower run times, the performance gets a major boost as seen in both tables.

The one open question is why the gpt-4.1+n-shot tool run took so long to answer questions (we can see times per question of five to six minutes on average). This is not due to the tool, the Azure API was just inexplicably at responding over the course of almost 24 hours. In other tests with the same setup (e.g. in July), the agent only took an average of 45 seconds to answer a question. In fact, all agent setup were **quicker in the July run by between 2 and 8 times**. 

## Error Analysis

<To be carried out on the best available configuration at the end of M3, likely M3 with n-shot>

# Evaluation iteration #1

We did a few cycles of generating a QA dataset and running the evaluation. The final results can be found in [this folder](https://github.com/statnett/Talk2PowerSystem_LLM/tree/main/evaluation_results/version_1).
We randomly shuffle and split the templates from the QA dataset into 3 parts / splits - train(80%), dev(10%) and test(10%). 
The dev split consists of 38 templates and 159 questions. 
The test split consists of 38 templates and 147 questions.

We have 3 experimental setups:
- Using gpt-4.0 as a model
- Using gpt-4.1 as a model
- Using gpt-4.1 as a model and N-Shot tool. For the N-Shot tool we index in the vector store all questions from all templates from the train and dev split. The parameters in the questions are replaced with placeholders. For example, ```$ObjectIdentity(0, cim:SubGeographicalRegion)``` is replaced with ```<SubGeographicalRegion>``` and ```$ValueFilter(cim:GeneratingUnit, cim:GeneratingUnit.maxOperatingP, xsd:float)``` - with ```<float>```

## Results 

Below table summarizes the results from the 3 experiments

|                  | Micro Mean Answer Score Dev | Macro Mean Answer Score Dev | Micro Mean Answer Score Test | Macro Mean Answer Score Test |
|:-----------------|----------------------------:|----------------------------:|-----------------------------:|-----------------------------:|
| gpt-4.0          |                      0.4151 |                      0.4671 |                       0.5170 |                       0.5382 |
| gpt-4.1          |                      0.6226 |                      0.6118 |                       0.6395 |                       0.6504 |
| gpt-4.1 + n-shot |                      0.6415 |                      0.6789 |                       0.7279 |                       0.7434 |

We see a significant improvement in the results with gpt-4.1 compared to gpt-4.0. However, the improvement from using the N-shot tool is lower than expected, especially on the dev split, since all of the questions from the it are actually indexed in the vector store and the LLM can use the tool to fetch them and generate the expected SPARQL queries.

Additional analysis of the errors are required, and also exploring and evaluating different ways to index the data for the N-Shot tool.

## Error analysis

## Tasks to address issues

- https://github.com/statnett/Talk2PowerSystem_PM/issues/122

