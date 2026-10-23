<!-- markdown-toc start - Don't edit this section. Run M-x markdown-toc-refresh-toc -->
**Table of Contents**

- [Evaluation iteration #3.1 (Oct 2026: GPT 5.4)](#evaluation-iteration-31-oct-2026-gpt-54)
- [Evaluation iteration #3 (M5, April 2026: GPT 5.4)](#evaluation-iteration-3-m5-april-2026-gpt-54)
- [Evaluation iteration #2.2 (M5, March 2026: GPT 5.2, 5.4)](#evaluation-iteration-22-m5-march-2026-gpt-52-54)
- [Evaluation iteration #2.1 (M4, Jan 2026: GPT 5.2)](#evaluation-iteration-21-m4-jan-2026-gpt-52)
- [Evaluation iteration #2 (M3, Sep 2025: GPT 4o, 4.1, 5, GPT-oss, Qwen3)](#evaluation-iteration-2-m3-sep-2025-gpt-4o-41-5-gpt-oss-qwen3)
    - [Results](#results)
        - [Summary/Analysis](#summaryanalysis)
    - [Error Analysis](#error-analysis)
        - [Autocomplete Tool Not Used](#autocomplete-tool-not-used)
        - [KGQA Corpus Generation Problem](#kgqa-corpus-generation-problem)
        - [Evaluation Framework Erroneously Detects an Error](#evaluation-framework-erroneously-detects-an-error)
        - [Autocomplete Tool Fails](#autocomplete-tool-fails)
        - [Data Problems in the Knowledge Graph](#data-problems-in-the-knowledge-graph)
        - [Problem with Ontology Understanding/Use](#problem-with-ontology-understandinguse)
        - [Summary](#summary)
    - [Open-source LLMs](#open-source-llms)
- [Evaluation iteration #1 (M2, Jun 2025: GPT 4o, 4.1)](#evaluation-iteration-1-m2-jun-2025-gpt-4o-41)
    - [Results](#results-1)
    - [Error analysis](#error-analysis)
- [User-identified Bad Conversations](#user-identified-bad-conversations)
    - [Inability to generalize knowledge about switches](#inability-to-generalize-knowledge-about-switches)
    - [Couldn't count transformers in substation](#couldnt-count-transformers-in-substation)
    - [Obtain rated currents and nominal voltage for a given Substation](#obtain-rated-currents-and-nominal-voltage-for-a-given-substation)
    - [Fails to use inferred properties when helpful/required](#fails-to-use-inferred-properties-when-helpfulrequired)
    - [Nearly perfect conversation](#nearly-perfect-conversation)
    - [Synchronous machines and generating units](#synchronous-machines-and-generating-units)

<!-- markdown-toc end -->

# Evaluation iteration #3.1 (Oct 2026: GPT 5.4)

The KGQA dataset and ontology schema versions remain unchanged from iteration #3. The evaluation library was updated to version 6.6.1, which introduces no functional changes compared to 6.1.0. All evaluations were conducted using the N-Shot Tool. Following third-party library updates, this evaluation aims to check for any performance degradation in the results.

| Model   | Micro (Dev) | Macro (Dev) | (Micro) Mean Tokens (Dev) | (Micro) Mean Time (Dev) |
|:------- |------------:|------------:|--------------------------:|------------------------:|
| gpt-5.4 |      0.9322 |      0.9185 |                  320275.8 |                   11.76 |

| Model   |        Micro (Test) | Macro (Test) | (Micro) Mean Tokens (Test) | (Micro) Mean Time (Test) |
|:--------|--------------------:|-------------:|---------------------------:|-------------------------:|
| gpt-5.4 |              0.8062 |       0.7653 |                   322720.4 |                    11.97 |

Evaluation results over the timeseries Q&A dataset:

| Model   |   Micro |   Macro | (Micro) Mean Tokens | (Micro) Mean Time |
|:--------|--------:|--------:|--------------------:|------------------:|
| gpt-5.4 | 0.5833  | 0.5833  |            601809.6 |             22.64 |

# Evaluation iteration #3 (M5, April 2026: GPT 5.4)

There is a new version of the KGQA dataset. The ontology schema is the same as for iteration #2. The evaluation library version is 6.1.0, which compares all steps in all reference groups, not just the steps from the last reference group. Below are given the evaluation results and error analysis

| Model                  | Micro (Dev) | Macro (Dev) | (Micro) Mean Tokens (Dev) | (Micro) Mean Time (Dev) |
|:-----------------------|------------:|------------:|--------------------------:|------------------------:|
| gpt-5.4 with n-shot    |      0.9237 |      0.9065 |                  339578.2 |                   17.44 |
| gpt-5.4 withоut n-shot |      0.7415 |      0.7090 |                  296516.3 |                   17.20 |

Error analysis of the samples with steps_score 0.0 (total of 9) for the experiment with the n-shot tool:
1. question_id: question_3e97030a6130ad356fb3f1090db71c84
  question_text: Can you identify all terminals connected to the b04002c8 topological island?

Reference Query:

```
PREFIX cim: <https://cim.ucaiug.io/ns#>
SELECT DISTINCT ?terminal WHERE {

?terminal a cim:Terminal ;

cim:Terminal.TopologicalNode/cim:TopologicalNode.AngleRefTopologicalIsland
<urn:uuid:b04002c8-53a3-11e8-a5aa-74e5f963e191> .

<urn:uuid:b04002c8-53a3-11e8-a5aa-74e5f963e191> a cim:TopologicalIsland
;

.

filter(<urn:uuid:b04002c8-53a3-11e8-a5aa-74e5f963e191> != ?terminal)

}
```

Actual Query:

```
PREFIX cim: <https://cim.ucaiug.io/ns#>
SELECT ?terminal ?terminalName ?terminalMrid WHERE {
    ?terminal a  cim:Terminal ;
    cim:Terminal.TopologicalNode ?topologicalNode  .
    ?topologicalNode a cim:TopologicalNode ;
    cim:TopologicalNode.TopologicalIsland  <urn:uuid:b04002c8-53a3-11e8-a5aa-74e5f963e191> .
    OPTIONAL {
        ?terminal  cim:IdentifiedObject.name ?terminalName .
    }   OPTIONAL {
        ?terminal cim:IdentifiedObject.mRID  ?terminalMrid .
    } 
} ORDER BY ?terminalName ?terminalMrid ?terminal
```

Issue: the NL question doesn't indicate that `/cim:TopologicalNode.AngleRefTopologicalIsland` should be used.

2. question_id: question_0d2547973c2e721714f6befb60a3156c - same as 1.

3. question_id: question_d03824ccff5e732c70cf0f48fcffa182
  question_text: Can you identify all scheduling areas associated with the same bidding zone as 553776dc?

Reference Query:

```
PREFIX nc: <https://cim4.eu/ns/nc#>
SELECT DISTINCT ?schedulingarea WHERE {

?schedulingarea a nc:SchedulingArea ;

nc:SchedulingArea.BiddingZone/nc:BiddingZone.SchedulingArea <urn:uuid:553776dc-295d-aa4b-a36e-f563acc71bb7>
.

<urn:uuid:553776dc-295d-aa4b-a36e-f563acc71bb7> a nc:SchedulingArea ;

.

filter(<urn:uuid:553776dc-295d-aa4b-a36e-f563acc71bb7> != ?schedulingarea)

}
```

Actual Query:

```
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX nc: <https://cim4.eu/ns/nc#>
SELECT ?biddingZone ?biddingZoneName ?schedulingArea ?schedulingAreaName  WHERE {
    <urn:uuid:553776dc-295d-aa4b-a36e-f563acc71bb7> a nc:SchedulingArea  ;
    nc:SchedulingArea.BiddingZone ?biddingZone .
    ?biddingZone a  nc:BiddingZone .
    OPTIONAL {
        ?biddingZone cim:IdentifiedObject.name ?biddingZoneName  .
    }   ?schedulingArea a nc:SchedulingArea ;
    nc:SchedulingArea.BiddingZone  ?biddingZone .
    OPTIONAL {
        ?schedulingArea cim:IdentifiedObject.name ?schedulingAreaName .
    } 
} ORDER BY ?schedulingAreaName ?schedulingArea
```

Issue: the actual query doesn't exclude the object from the question

4. question_id: question_4d9c6c49aa9954aeae2eac3e15e7dce2
   question_text: What conforming load groups are linked to the energy consumer f1769722?

Reference Query:

```
SELECT DISTINCT ?conformloadgroup WHERE {

?conformloadgroup a cim:ConformLoadGroup ;

cim:ConformLoadGroup.EnergyConsumers/cimr:connectedTo <urn:uuid:f1769722-9aeb-11e5-91da-b8763fd99c5f>
.

<urn:uuid:f1769722-9aeb-11e5-91da-b8763fd99c5f> a cim:ConformLoad ;

.

filter(<urn:uuid:f1769722-9aeb-11e5-91da-b8763fd99c5f> != ?conformloadgroup)

}
```

Actual Query:

```
PREFIX cim: <https://cim.ucaiug.io/ns#>
SELECT ?conformloadgroup ?name ?mrid WHERE {
    ?conformloadgroup a  cim:ConformLoadGroup ;
    cim:ConformLoadGroup.EnergyConsumers 
            <urn:uuid:f1769722-9aeb-11e5-91da-b8763fd99c5f> .
    OPTIONAL {
        ?conformloadgroup  cim:IdentifiedObject.name ?name .
    }   OPTIONAL {
        ?conformloadgroup cim:IdentifiedObject.mRID  ?mrid .
    }   FILTER (<urn:uuid:f1769722-9aeb-11e5-91da-b8763fd99c5f> !=  ?conformloadgroup) 
}
```

Issue: the NL question doesn't indicate well that `/cimr:connectedTo` should be used

5. question_id: question_0ba15058b401d0e7b10cac1acc02ed72
  question_text: Can you identify all line circuits that correspond to the power flow configuration urn:uuid:b040037a-53a3-11e8-a5aa-74e5f963e191?

Reference Query:

```
PREFIX cim: <https://cim.ucaiug.io/ns#>
PREFIX nc: <https://cim4.eu/ns/nc#>
SELECT DISTINCT ?linecircuit WHERE {

?linecircuit a nc:LineCircuit ;

nc:Circuit.IdentifyingTerminal/cim:Terminal.SvPowerFlow <urn:uuid:b040037a-53a3-11e8-a5aa-74e5f963e191>
.

<urn:uuid:b040037a-53a3-11e8-a5aa-74e5f963e191> a cim:SvPowerFlow ;

.

filter(<urn:uuid:b040037a-53a3-11e8-a5aa-74e5f963e191> != ?linecircuit)

}
```

Actual Query:

```
PREFIX nc: <https://cim4.eu/ns/nc#>
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
PREFIX cim: <https://cim.ucaiug.io/ns#>
SELECT DISTINCT ?linecircuit ?name ?mrid WHERE {
    ?svpf cim:IdentifiedObject.mRID  ?mridValue .
    FILTER(?mridValue =  "b040037a-53a3-11e8-a5aa-74e5f963e191 " 
        ^^xsd:string)   ?svpf a cim:SvPowerFlow .
    ?linecircuit a nc:LineCircuit  ;
    nc:Circuit.IdentifyingTerminal/cim:Terminal.SvPowerFlow  ?svpf .
    OPTIONAL {
        ?linecircuit cim:IdentifiedObject.name ?name .
    }   OPTIONAL {
        ?linecircuit cim:IdentifiedObject.mRID ?mrid .
    }  FILTER(?svpf  != ?linecircuit) 
}
```

Issue: cim:SvPowerFlow lacks cim:IdentifiedObject.mRID, because cim:SvPowerFlow is not subclass of cim:IdentifiedObject, and the agent is confused. Since we don't index the mrids and mrids significant parts in the autocomplete index (due to the specifics in the way these identifies are tokenized), we must not refer to such objects using mrids or mrids significant parts.

6. question_id: question_6bfc5a268802516aa7b60bb7dc52587d
   question_text: Find all bays that belong to the same voltage level as KRISTIAN300KV1.

Reference Query:

```
PREFIX cimr: <https://cim.ucaiug.io/rules#>
PREFIX cim: <https://cim.ucaiug.io/ns#>
SELECT DISTINCT ?bay WHERE {

?bay a cim:Bay ;

cim:Bay.VoltageLevel/cimr:hasPart <urn:uuid:9ba118a2-7cb0-a54b-ac6e-277cf55bfd4d>
.

<urn:uuid:9ba118a2-7cb0-a54b-ac6e-277cf55bfd4d> a cim:Bay ;

.

filter(<urn:uuid:9ba118a2-7cb0-a54b-ac6e-277cf55bfd4d> != ?bay)

}
```

Actual Query:

```
PREFIX cim: <https://cim.ucaiug.io/ns#>
SELECT ?bay ?name WHERE {
    ?target a cim:Bay ;
    cim:IdentifiedObject.name  ?targetName ;
    cim:Bay.VoltageLevel ?vl .
    FILTER (?target = 
        <urn:uuid:9ba118a2-7cb0-a54b-ac6e-277cf55bfd4d>)
    ?bay a cim:Bay ;
    cim:Bay.VoltageLevel ?vl ;
    cim:IdentifiedObject.name ?name 
    .
} ORDER BY ?name
```

Issue: the NL question doesn't indicate well that `/cimr:hasPart` should be used


7. question_id: question_79feadd4e4d1e3fb717bdde4e0e43175
   question_text: Show me the AC line segments that form part of 04 TELEMA2 ACLS6 and
    have a b0ch charging susceptance of 0.

Reference Query:

```
SELECT DISTINCT ?aclinesegment WHERE {

?aclinesegment a cim:ACLineSegment ;

cimr:isPart <urn:uuid:da8af45c-5a67-7049-b34c-d36779c66904> ;

cim:ACLineSegment.b0ch "0"^^xsd:float .

<urn:uuid:da8af45c-5a67-7049-b34c-d36779c66904> a cim:Line ;

.

filter(<urn:uuid:da8af45c-5a67-7049-b34c-d36779c66904> != ?aclinesegment)

}
```

Actual Query:

```
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#>
PREFIX cimr: <https://cim.ucaiug.io/rules#>
PREFIX cim: <https://cim.ucaiug.io/ns#>
SELECT ?aclinesegment ?name ?mrid ?b0ch WHERE {
    ?aclinesegment a  cim:ACLineSegment ;
    cimr:isPart <urn:uuid:3f90847f-9450-47aa-a2fa-714cc5353867> 
    ;
    cim:ACLineSegment.b0ch ?b0ch .
    FILTER (?b0ch =  "0"^^xsd:float)  OPTIONAL {
        ?aclinesegment cim:IdentifiedObject.name ?name
        .
    }  OPTIONAL {
        ?aclinesegment cim:IdentifiedObject.mRID ?mrid .
    }
    FILTER (?aclinesegment != <urn:uuid:3f90847f-9450-47aa-a2fa-714cc5353867>)
} ORDER BY ?name
```

Issue: Correct query, but with wrong IRI. This is caused by the fact that the autocomplete search is called with "04 TELEMA2 ACLS6" but with the wrong class "cim:ACLineSegment" (04 TELEMA2 ACLS6 refers to cim:Line in the question)

8. question_id: question_f572dfcc5e04cbcef21ee9a94da184a4
  question_text: I need to find bays within a substation that are associated with
    the voltage level ENGENE 132 VL1.

Reference Query:

```
PREFIX cimr: <https://cim.ucaiug.io/rules#>
PREFIX cim: <https://cim.ucaiug.io/ns#>
SELECT DISTINCT ?bay WHERE {

?bay a cim:Bay ;

cim:Bay.VoltageLevel/cimr:connectedThroughPart <urn:uuid:681a1e17-5a55-11eb-a658-74e5f963e191>
.

<urn:uuid:681a1e17-5a55-11eb-a658-74e5f963e191> a cim:VoltageLevel ;

.

filter(<urn:uuid:681a1e17-5a55-11eb-a658-74e5f963e191> != ?bay)

}
```

Actual Query:

```
PREFIX cim: <https://cim.ucaiug.io/ns#>
SELECT ?bay ?bayName ?substation ?substationName WHERE {
    ?bay a cim:Bay  ;
    cim:Bay.VoltageLevel <urn:uuid:681a1e17-5a55-11eb-a658-74e5f963e191> ;
    cim:IdentifiedObject.name ?bayName .
    <urn:uuid:681a1e17-5a55-11eb-a658-74e5f963e191>     a cim:VoltageLevel ;
    cim:VoltageLevel.Substation ?substation .
    ?substation a cim:Substation ;
    cim:IdentifiedObject.name   ?substationName .
} ORDER BY ?bayName
```

Issue: The NL query doesn't hint usage of `/cimr:connectedThroughPart`, also `within a substation` is confusing, because the reference query does't select any substation at all.

9. question_id: question_7b9aaf02802430628fbbe8f65736f913
   question_text: Can you identify all topological nodes that are associated with OSKARSHAMN
    as the angle reference island?

 Reference Query:

```
 SELECT DISTINCT ?topologicalnode WHERE {

?topologicalnode a cim:TopologicalNode ;

cim:TopologicalNode.AngleRefTopologicalIsland <urn:uuid:b04002c8-53a3-11e8-a5aa-74e5f963e191>
.

<urn:uuid:b04002c8-53a3-11e8-a5aa-74e5f963e191> a cim:TopologicalIsland
;

.

filter(<urn:uuid:b04002c8-53a3-11e8-a5aa-74e5f963e191> != ?topologicalnode)

}
```

Actual Query:

```
PREFIX cim: <https://cim.ucaiug.io/ns#>
SELECT ?island ?islandName ?topologicalnode ?topologicalnodeName WHERE  {
    <urn:uuid:f17695ec-9aeb-11e5-91da-b8763fd99c5f> a cim:TopologicalNode  .
    ?island a cim:TopologicalIsland ;
    cim:TopologicalIsland.AngleRefTopologicalNode  <urn:uuid:f17695ec-9aeb-11e5-91da-b8763fd99c5f> .
    OPTIONAL {
        ?island  cim:IdentifiedObject.name ?islandName .
    }  ?topologicalnode a cim:TopologicalNode  ;
    cim:TopologicalNode.TopologicalIsland ?island .
    OPTIONAL {
        ?topologicalnode cim:IdentifiedObject.name ?topologicalnodeName  .
    }   FILTER(?topologicalnode != ?island) 
} ORDER BY ?topologicalnodeName  ?topologicalnode
```

Issue: Issue with the autocomplete search. It is called with "OSKARSHAMN" but with the wrong class "cim:TopologicalNode" (OSKARSHAMN refers to cim:TopologicalIsland in the question)

| Model                  |        Micro (Test) | Macro (Test) | (Micro) Mean Tokens (Test) | (Micro) Mean Time (Test) |
|:-----------------------|--------------------:|-------------:|---------------------------:|-------------------------:|
| gpt-5.4 with n-shot    |              0.8104 |       0.7826 |                   340724.4 |                    18.31 |
| gpt-5.4 without n-shot |              0.7402 |       0.6933 |                   300999.9 |                    16.18 |

Evaluation results over the timeseries Q&A dataset:

| Model               |   Micro |   Macro | (Micro) Mean Tokens | (Micro) Mean Time |
|:--------------------|--------:|--------:|--------------------:|------------------:|
| gpt-5.4 with n-shot | 0.46875 | 0.46875 |            544440.2 |             27.66 |

# Evaluation iteration #2.2 (M5, March 2026: GPT 5.2, 5.4)

The KGQA dataset is the same as for the iteration #2. The ontology schema is changed. The idea is to evaluate the chatbot with the latest GPT 5.4 model as we observed slow responses with GPT 5.2 on cim.ontotext. Below are given the evaluation results

| Model                             |    Micro (Dev) |    Macro (Dev) | (Micro) Mean Tokens (Dev) | (Micro) Mean Time (Dev) |
|:----------------------------------|---------------:|---------------:|--------------------------:|------------------------:|
| gpt-5.2 with n-shot               |         0.8684 |         0.8607 |                  300381.4 |                   13.40 |
| gpt-5.2 with n-shot II run        |         0.8842 |         0.8913 |                  307792.8 |                   13.02 |
| gpt-5.4 with n-shot               |         0.9316 |         0.9393 |                  346163.3 |               **12.57** |
| gpt-5.4 without n-shot            |         0.8316 |         0.8107 |                  290192.9 |                   14.51 |
| gpt-5.4 with n-shot Responses API | ****0.9632**** | ****0.9693**** |                  325370.1 |                   16.23 |
| azure-gpt-5.2 with n-shot         |         0.9105 |         0.9147 |                  300773.9 |                   16.85 |
| azure-gpt-5.4 with n-shot         |         0.9263 |         0.9233 |                  344229.8 |                   21.73 |

| Model         | Micro (Test) | Macro (Test) | (Micro) Mean Tokens (Test) | (Micro) Mean Time (Test) |
|:--------------|-------------:|-------------:|---------------------------:|-------------------------:|
| gpt-5.2       |       0.8500 |       0.8410 |                   284407.0 |                    13.75 |
| gpt-5.4       |       0.8722 |       0.8750 |                   348290.6 |                    13.58 |
| azure-gpt-5.2 |       0.8833 |       0.8680 |                   301550.6 |                    18.20 |
| azure-gpt-5.4 |       0.9000 |       0.9040 |                   352917.4 |                    21.19 |

The rate limits for the gpt-5.2 and gpt-5.4 are the same, i.e.

- Token limits - 40,000,000 TPM
- Request and other limits - 15,000 RPM
- Batch queue limits - 15,000,000,000 TPD
 
The rate limits for azure-gpt-5.2 and azure-gpt-5.4 are the same, i.e. 2,000,000 TPM (which is the maximum allowed without requesting an increase from Azure). Both deployments are in the Sweden Central region.

On the dev split we observe a negligible improvement in the execution time with gpt-5.4 with n-shot compared to gpt-5.2 with n-shot. Both Azure models with n-shot perform worse in term of execution time. The execution time with gpt-5.4 without n-shot is worse compared to gpt-5.4 with n-shot. The quality is also worse. The evaluation results with gpt-5.4 with n-shot and Responses API also show no improvement in terms of execution time, but the quality results are pretty good, and so far are the best.

# Evaluation iteration #2.1 (M4, Jan 2026: GPT 5.2)

The KGQA dataset is the same as for the iteration #2. The ontology schema is changed, and also the tools (a new diagrams tool is added). The idea is to evaluate the chatbot with the n-shot tool with the latest GPT 5.2 model as we observed significantly slow responses with GPT 5 on cim.ontotext. Below are the evaluation results, which so far are the best in terms of steps score and execution time.

| Split  | Micro     | Macro    | (Micro) Mean Tokens  | (Micro) Mean Time |
|:--------|------------:|------------:|--------------------------------:|----------------------------:|
| Dev   | 0.9316   |  0.9307  | 300770.1                        | 16.65                        | 
| Test  | 0.8889   |  0.8960  | 301527.2                        | 16.83                         | 

# Evaluation iteration #2 (M3, Sep 2025: GPT 4o, 4.1, 5, GPT-oss, Qwen3)

This evaluation is based on the second major version of the automatically generated KGQA dataset as described [here](https://github.com/statnett/Talk2PowerSystem/wiki/KGQA-Corpus-Generation). The second version of the dataset contains a much fuller coverage of the extended ontology and asks questions about 107 classes of objects in the graph. It contains over 1600 templates and 5600 unique questions. For practical limitations, the evaluation was carried out over 100 randomly selected templates (i.e. ~6% of the full dataset) split into a dev and test set.

So the dataset is split in the following way:
- 1500+ templates and 5300 questions for the train split (used for the dynamic n-shot tool)
- 50 templates and 190 questions for the dev split (used for error analysis and iterative improvement of the agent)
- 50 templates and 180 questions for the test split (used to independently measure improvements in agent performance)

The experimental setups considered is a combination of the following:
- Model used with gpt-4o, gpt-4.1 and gpt-5.0 as possible options
- System version, mostly focused on comparing the effectiveness of the dynamic n-shot learning tool

## Results

As mentioned, evaluation was carried out over the dev and test splits. Results are presented independently for the two splits.

Below the table summarizes the results from the evaluations:

| System           | Model     | Micro (Dev) | Macro (Dev) | (Micro) Mean Tokens (Dev) | (Micro) Mean Time (Dev) |
|:-----------------|----------:|------------:|------------:|--------------------------:|------------------------:|
| M3, no n-shot    | gpt-4o    |  0.4105     |  0.4310     | 226078.4                  |   34.67                 |
| M3, no n-shot    | gpt-4.1   |  0.5211     |  0.5407     | 251042.5                  |   64.11                 |
| M3, no n-shot    | gpt-5     |  0.6632     |  0.7087     | 295300.4                  |   69.63                 |
| M3 with n-shot   | gpt-4o    |  0.7526     |  0.7690     | 339335.5                  |   50.25                 |
| M3 with n-shot   | gpt-4.1   |  0.7053     |  0.7133     | 307769.2                  |   77.58                 |
| M3 with n-shot   | gpt-5     |  0.7684     |  0.8133     | 370230.9                  |   89.28                 |
| GDB TTYG (Base)* | gpt-4o    |  0.2021     |  0.2277     | 173960.8                  |   31.57                 |
| GDB TTYG (M3)    | gpt-4.1   |  0.5421     |  0.5657     | 219732.0                  |   45.28                 |

\* 2 of the questions always hit the rate limits of the LLM deployment.

The columns are:
- **System**: Shows what underlying version of the agent is used.
    - *M3* means the project developed chatbot with fully developed instructions
    - *n-shot* is the use of the dynamic n-shot learning tool which gives example queries to the agent on request. It is a custom tool developed for our project and not available in GDB TTYG.
    - *GDB TTYG (Base)* shows the capabilities of an LLM with access to the knowledge graph but no custom work on instructions and ontology presentation.
    - *GDB TTYG (M3)* uses the GDB TTYG development but with the instructions and new tools incorporated in GDB over the last nine months.
and optimized ontology as available at the end of Milestone 3.
- **Model**: Currently, experiments are using gpt-4o and gpt-4.1 with an eye towards also testing the performance of gpt-5.0 (currently blocked
by rate limits of the deployed model).
- **Micro (Dev)**: The Micro Mean Answer Score over the dev set
- **Macro (Dev)**: The Macro Mean Answer Score over the dev set
- **Tokens (Dev)**: The mean token usage per question over the dev set
- **Time (Dev)**: The mean time spent to answer a question over the dev set

| System           | Model     | Micro (Test) | Macro (Test) | (Micro) Mean Tokens (Test) | (Micro) Mean Time (Test) |
|:-----------------|----------:|-------------:|-------------:|---------------------------:|-------------------------:|
| M3, no n-shot    | gpt-4o    | 0.4444       | 0.4433       | 229658.5                   | 35.36                    |
| M3, no n-shot    | gpt-4.1   | 0.5111       | 0.5320       | 236040.3                   | 61.06                    |
| M3, no n-shot    | gpt-5     | 0.7611       | 0.7893       | 292257.6                   | 80.61                    |
| M3 with n-shot   | gpt-4o    | 0.6500       | 0.7190       | 332144.0                   | 49.22                    |
| M3 with n-shot   | gpt-4.1   | 0.6611       | 0.6820       | 308897.6                   | 77.78                    |
| M3 with n-shot   | gpt-5     | 0.8056       | 0.8570       | 378367.4                   | 96.74                    |
| GDB TTYG (Base)* | gpt-4o    | 0.2584       | 0.2957       | 182650.4                   | 33.11                    |
| GDB TTYG (M3)    | gpt-4.1   | 0.5611       | 0.5650       | 210608.4                   | 43.52                    |

\* 2 of the questions always hit the rate limits of the LLM deployment.

Columns in this second table are the same as over the first, except the numbers are calculated over the 50 templates/180 questions in the test set
rather than the 50 templates/190 questions in the dev set.

### Summary/Analysis

Edit (24.10.2025): After tests with GPT-5 were carried out, it has shown to result in an agent with a significantly higher performance. It still benefits
from the dynamic n-shot tool to a significant degree but even without it, it outperforms the previously best configuration of GPT-4.1 + n-shot. As a note, it is both notably slower and more expensive than the alternatives. In fact, we never managed to get the token limits raised on the Azure-deployed GPT-5 so the test was run with the public OpenAI API endpoint. This can present a hurdle with deployment in practice.

The best performing system of the currently tested is an agent with the latest instructions and ontology, using gpt-4.1 and with access to the dynamic n-shot learning tool providing SPARQL examples. We can expect this agent to provide fully accurate answer to at least 70% of questions similar to our automatically generated KGQA corpus. The cause for the other 30% is not necessarily failure of the agent, sometimes the problem is in the evaluation or in the generated questions themselves. A more detailed breakdown is available in the next section on Error Analysis.

To see the effect of the improved instructions and ontology over the course of the project, we compare the GDB TTYG (Base) model to the gpt-4o agent with no n-shot. As mentioned earlier, the baseline provided here is not a match for the demo shown at the project launch. Instead, it presents an LLM's ability to deal with the data without additional work. Ultimately, we see the addition of the autocomplete tool combined with improvements in ontology presentation and detailed instructions account for an increase of answer success from 20% to 41%.

To see the effect of model, we compare gpt-4o with gpt-4.1. While gpt-4.1 is a more expensive model and should outperform gpt-4o handily, gpt-4o is actually faster most of the time and with the addition of reliable n-shot learning at query time the difference between models is virtually removed. In fact, the 4.0-powered agent outperformed the 4.1-powered agent on the dev set but that is within the scope of regular variability in publicly hosted models.

The dynamic n-shot learning tool proves to be the biggest factor here. Loaded with over 5000 sample question-SPARQL query pairs, it not only massively improves the performance of the chatbots but it also narrows down the difference in model capability by allowing gpt-4o to match the performance of the more powerful GPT-4.1.

An open question is why all models are slower to answer questions in this set of tests than they were in the M2 tests at the end of June. The ontology is larger this time which leads to higher input token usage but that alone cannot account for the 40%-70% longer response times observed. We also observe  difference in response times on different days with the "GDB TTYG (M3)" and "M3, no n-shot, GPT-4.1" setups being virtually identical but the latter responding significantly faster.

## Error Analysis

This error analysis is performed based on the agent version from the end of M3 using gpt-4.1 as LLM and with access to a dynamic n-shot learning tool fed the train portion of the KGQA dataset from the end of M3.

The full KGQA dataset version is available [here](https://github.com/statnett/Talk2PowerSystem_LLM/blob/main/evaluation_results/version_2/question_instances_full_M3_202509.yaml)

The full results are available [here](https://github.com/statnett/Talk2PowerSystem_LLM/tree/main/evaluation_results/version_2/gpt-4.1%2Bn-shot)

The automatic evaluation procedure determined that the agent failed to provide the expected answer on 56 of the 190 questions in the dev set. We are only analyzing the mistakes in the dev set to inform improvements on the agent in order to keep the test set as an independent metric of quality i.e. to ensure our fixes are addressing general problems and not specific mistakes only. The analysis determined several categories of errors and we'll examine each individually before giving a summary.

### Autocomplete Tool Not Used

**Related Errors**: 22

**Description**: The agent very frequently chooses not to use the autocomplete tool and instead uses SPARQL to retrieve parameter URIs. While it is successful in doing so much of the time, it's success when using the autocomplete tool is still higher. Besides, the autocomplete tool uses fewer tokens
and is much less error prone. Note that while this is related to 22 errors, it is not the cause of all of them but is however a more broad note on the agent behavior.

**Solution**: Examine whether something in the instructions is causing the agent to prefer SPARQL queries over using the autocomplete tool and address it.

### KGQA Corpus Generation Problem

**Related Errors**: 19

**Description**: There are a few different issues here and some of them are too broad to address definitely. They include things such as

* Awkwardly/incorrectly worded natural language questions- much rarer than in the previous version but still present in a few cases.
* Overlap in parameter values, specifically using cimr:hasPart and cimr:hasPartTransitive to point at the same object in a question.
* Queries returning duplicate values because they do not use distinct.
* Looped question where the desired output and a parameter are the same object.

**Solution**:
1. Make it so each set of parameters does not contain duplicated URIs.
2. Include distinct in final SPARQL queries.
3. Ensure outputs don't match any of the parameter values (i.e. looped questions)
4. Ensure multi-step queries do not involve inverse properties.

### Evaluation Framework Erroneously Detects an Error

**Related Errors**: 11

**Description**: Sometimes a corpus query and agent query return the same set of answers but one (or both) has duplicate values. There is perfect overlap in the actual set but the SPARQL query metric right now demands match in not just the returned URIs but the number of times they are returned.

**Solution**: Use the metric for sets of values rather than demanding exact match. The LLM is capable of removing the duplicated information when required.

### Autocomplete Tool Fails

**Related Errors**: 7

**Description**: Sometimes the autocomplete tool fails to return the desired object and not because the LLM has input incorrect filters. While this is related to 7 error instances it is really only decisive in causing 3-4 errors so it's a minor but present issue.

**Solution**: Examine specific mistakes and determine if tool can be improved.

### Data Problems in the Knowledge Graph

**Related Errors**: 7

**Description**: A relatively minor factor but analysis revealed that some objects in the graph have MRIDs in their URI but do not have the corresponding property. This includes cim:DiagramObjectPoint and cim:SvPowerFlow.

**Solution**: Add mrid and mridSignificantPart to all objects that have an mrid in their URI.

### Problem with Ontology Understanding/Use

**Related Errors**: 37

**Description**: This is the largest category but comes in last because it is also the broadest and is used as a catch all for all instances where
the agent produced a query that failed to obtain the desired result. There are some lessons here but most fixes would only address individual class or property issues.

**Solution**: Rough notes from individual templates:
* The agent frequently confuses use of cimr:hasPartTransitive- either not using it when expected or trying to use it to cover properties which it does not span
* Template expects cim:AuxiliaryEquipment.Terminal but agent used cim:ConductingEquipment.Terminals
* Template expects cim:VoltageLevel.Bays/cimr:hasPartTransitive to be used but the agent only uses cimr:hasPartTransitive which does not return any results. According to the ontology cim:VoltageLevel.Bays is a kind of cimr:hasPart so is the agent wrong or is the ontology?
* Agent refuses to write a query that uses cim:DiagromObjectPoint
* Agent refuses to write a query that uses cim:SvPowerFlow
* Template expects cimr:connectedThroughPart but agent usually tries to use ConductingEquipment.BaseVoltage
* Template asks the agent to connect cim:ConformLoad to cim:NonConformLoad using cimr:connectedTo. It is either a bad question or the agent doesn't understand how to do it most of the time (but does succeed once).
* Template expects tries use of cim:PowerSystemResource.Assets but agent tries to use cimr:connectedThroughPart instead
* Significant misunderstanding in GridStateAlteration class and corresponding properties/neighbouring classes
* Agent used cim:ConductivityNodeContainer (class) in place of cim:ConnectivityNode.ConnectivityNodeContainer (property)

### Summary

The highest level recommendations are:
* Instruct the agent to use autocomplete more consistently
* Some improvements for KGQA generation code before next iteration of the dataset
* Change the way the evaluation framework calculates SPARQL result matches to compare sets
* Explore improvements of autocomplete tool setup
* Add mrid and mridSignificantPart to KG objects that are missing it
* Explore ways to clarify some classes and properties that confuse the agent
     * Especially which properties are and are not spanned by cimr:hasPartTransitive and cimr:connectedThroughPart

## Open-source LLMs

We ran a series of tests with open source models to evaluate their suitability as local replacements to the GPT models previously evaluated. For quicker results, not all models were run locally but all models presented in the table below are open, available for download and can be used for commercial purposes when hosted locally.

Advantages of locally hosted models:
* Much more predictable and reliable performance
* Quicker response times (depending on specific model and GPU allocation but **15-30s per question** in tests depending on model)
* Possibility to adapt model to our particular requirements with fine-tuning
* Predictability in cost
* Guaranteed control over all data

A final thing to consider is how much infrastructure is required to run these models locally. The last column shows the number of 80GB GPUs required to run each of the models and varies from 1 GPU (for 8-bit precision small coder model) to 36 GPUs (for the largest QWEN3 model). These requirements are for simply running the models, fine-tuning them requires significantly more resources.

| Model                                                      | Micro (Dev) | Macro (Dev) | GPU memory required (GB) |
| :--------------------------------------------------------- | :---------- | :---------- | :----------------------- |
| Qwen3-Next-80B-A3B-Thinking                                | 0.12        | 0.18        | 6 * 80                   |
| Qwen3-Next-80B-A3B-Instruct                                | 0.60        | 0.60        | 6 * 80                   |
| Qwen3-Next-80B-A3B-Instruct Local Evaluation               | 0.57        | 0.60        | 6 * 80                   |
| Qwen3-Next-80B-A3B-Instruct Local evaluation + n-shot tool | 0.55        | 0.59        | 6 * 80                   |
| Qwen3-235B-A22B-Instruct-2507                              | 0.61        | 0.65        | 16 * 80                  |
| Qwen3-235B-A22B-Instruct-2507-FP8                          | **0.62**    | **0.66**    | 8 * 80                   |
| Qwen3-235B-A22B-Instruct-2507-FP8 + n-shot tool            | 0.37        | 0.43        | 8 * 80                   |
| Qwen3-30B-A3B-Instruct-2507                                | 0.39        | 0.42        | 2 * 80                   |
| Qwen3-Coder-30B-A3B-Instruct                               | 0.53        | 0.55        | 2 * 80                   |
| Qwen3-Coder-30B-A3B-Instruct-FP8                           | 0.46        | 0.47        | 1 * 80                   |
| Qwen3-Coder-30B-A3B-Instruct-FP8 Local evaluation          | 0.56        | 0.57        | 2 * 80                   |
| Qwen3-Coder-30B-A3B-Instruct-FP8 + n-shot tool             | 0.49        | 0.50        | 1 * 80                   |
| Qwen3-Coder-480B-A35B-Instruct                             | 0.61        | 0.62        | 36 * 80                  |

The evaluation focuses on the Qwen3 family of models, which varies in size and purpose. After testing a selection, we have identified two candidates of interest. The mid-sized Qwen3-235B-A22B-Instruct-2507 and especially coding-focused Qwen3-Coder-30B-A3B-Instruct are the most promising. The best result was obtained from running the coder model locally where it produced *0.62* F1 Micro over the dev set which is better than GPT-4.1 without the n-shot tool. While GPT-5 obtains *0.66* under the same circumstances, the difference is small enough that it might be overcome with adaptation of the agent. While the Coder model is great at SPARQL generation, the larger general model comes very close in performance and the expectation is it should be able to handle more varied and complex input from the user.

Surprisingly, providing Qwen3 models with the n-shot tool has proven underwhelming. It either makes minimal difference or in one case results in significant degradation of the results. These are preliminary results and we have yet to examine the cause. Theoretically, the input of the n-shot tool should be just as helpful to the Qwen models as it is for GPT ones so we need to examine what is causing this issue.

As a side note, one aspect of the variability in performance of externally hosted models (including Azure deployment) is that we have no control on the load the service provider is experiencing. During times of high load, model response times could be higher and we expect that sometimes the model are run at higher quantization (i.e. 8-bit or even 4-bit precision) which leads to worse performance.

In short:
* The two best candidates for locally hosted models are Qwen3-235B-A22B-Instruct-2507 and Qwen3-Coder-30B-A3B-Instruct.
* They would provide much quicker answers (<30s vs ~90s for GPT-5).
* Their answers would be more consistent and predictable.
* While the coder model is great at generating SPARQL queries, the larger general model should be more flexible.
* The coder model can be run on two 80GB GPUs, while the larger would require 18.
* There is a problem with the tests of the dynamic n-shot tool. It doesn't seem to improve performance but we need to examine what is going wrong.

# Evaluation iteration #1 (M2, Jun 2025: GPT 4o, 4.1)

We did a few cycles of generating a QA dataset and running the evaluation. The final results can be found in [this folder](https://github.com/statnett/Talk2PowerSystem_LLM/tree/main/evaluation_results/version_1).
We randomly shuffle and split the templates from the QA dataset into 3 parts / splits - train(80%), dev(10%) and test(10%).
The dev split consists of 38 templates and 159 questions.
The test split consists of 38 templates and 147 questions.

We have 3 experimental setups:
- Using gpt-4o as a model
- Using gpt-4.1 as a model
- Using gpt-4.1 as a model and N-Shot tool. For the N-Shot tool we index in the vector store all questions from all templates from the train and dev split. The parameters in the questions are replaced with placeholders. For example, ```$ObjectIdentity(0, cim:SubGeographicalRegion)``` is replaced with ```<SubGeographicalRegion>``` and ```$ValueFilter(cim:GeneratingUnit, cim:GeneratingUnit.maxOperatingP, xsd:float)``` - with ```<float>```

## Results

The tables below summarize the results from the 3 experiments

|                  | Micro (Dev) | Macro (Dev) | (Micro) Mean Tokens (Dev) | (Micro) Mean Time (Dev) |
|:-----------------|------------:|------------:|--------------------------:|------------------------:|
| gpt-4o           |   0.4151    | 0.4671      | 162510.9                  | 24.65                   |
| gpt-4.1          |   0.6226    | 0.6118      | 190690.9                  | 41.72                   |
| gpt-4.1 + n-shot |   0.6415    | 0.6789      | 207942.5                  | 45.55                   |

|                  | Micro (Test) | Macro (Test) | (Micro) Mean Tokens (Test) | (Micro) Mean Time (Test) |
|:-----------------|------------:|--------------:|---------------------------:|-------------------------:|
| gpt-4o           |   0.5170    | 0.5382        | 164333.5                   | 25.29                    |
| gpt-4.1          |   0.6395    | 0.6504        | 181748.3                   | 39.55                    |
| gpt-4.1 + n-shot |   0.7279    | 0.7434        | 216394.4                   | 46.36                    |

We see a significant improvement in the results with gpt-4.1 compared to gpt-4o. However, the improvement from using the N-shot tool is lower than expected, especially on the dev split, since all of the questions from it are actually indexed in the vector store and the LLM can use the tool to fetch them and generate the expected SPARQL queries.

Additional analysis of the errors are required, and also exploring and evaluating different ways to index the data for the N-Shot tool.

## Error analysis
Task to address issues:
- [#122 Literal term equality](https://github.com/statnett/Talk2PowerSystem_PM/issues/122)

# User-identified Bad Conversations

This is a section dedicated to analyzing user-reported complaints about chatbot behavior. This is a more free-form and informal evaluation of its quality and user frustrations. Initially, we start by analyzing a log of conversations reported mostly by Vlado and Svein.

User-identified bad conversations as of the end of October 2025 is available in [#171](https://github.com/statnett/Talk2PowerSystem_PM/issues/171). We analyze separately each reported conversation.

## Inability to generalize knowledge about switches
Question 1: Give me 5 switches that are normally closed
Question 2: all such switches in Kristiansand
Reported by: Vlado
Replicated by: Andrey
Cause of error: The agent doesn't make the correct connection between Switch and Substation. Specifically, after it successfully identifies the URI of the Substation correctly, it attempts to collects the requested list of cim:Switch with the following query:

```sparql
PREFIX cim: <https://cim.ucaiug.io/ns#> 
PREFIX xsd: <http://www.w3.org/2001/XMLSchema#> 
SELECT ?switch ?name WHERE {
  ?switch a cim:Switch.
  ?switch cim:Switch.normalOpen ?normalOpen.
  FILTER(?normalOpen = "false"^^xsd:boolean)
  ?switch cim:Equipment.EquipmentContainer <urn:uuid:f176965a-9aeb-11e5-91da-b8763fd99c5f>.
  OPTIONAL { ?switch cim:IdentifiedObject.name ?name }
}
```
Specifically, here we see the agent attempt `cim:Equipment.EquipmentContainer` to connect Switch to Substation but that only reaches cim:Bay. We actually need it to use `cim:Equipment.EquipmentContainer/cimr:connectedThroughPart` to reach a Substation.

Next steps: Our analysis of M3 failure of the GPT-4.1 model already identified this issue. A task to address it has been created and planned for this Milestone: [#241 Improve chatbot understanding of inferred properties](https://github.com/statnett/Talk2PowerSystem_PM/issues/241) 

## Couldn't count transformers in substation
Question: tell me if there are substations with more than 1 transformer in them?
Reported by: Nikola
Replicated by: Andrey
Cause of Error: Agent behavior is quite inconsistent on this question. It shows significant confusion on the part of the agent on how to connect Substation to PowerTransformer.

On two out of four runs, it successfully used the following query:
```sql
PREFIX cim: <https://cim.ucaiug.io/ns#>
SELECT ?substation (COUNT(?transformer) AS ?transformerCount) WHERE {
    ?substation a cim:Substation .
    ?substation cim:EquipmentContainer.Equipments ?transformer .
    ?transformer a cim:PowerTransformer .
} GROUP BY ?substation HAVING (COUNT(?transformer) > 1)
```
This is the correct way to retrieve the requested information.

On two out of four runs, it produces a different type of incorrect query to the one observed by Nikola:
```sql
PREFIX cim: <https://cim.ucaiug.io/ns#> 
SELECT ?substation (COUNT(?transformer) AS ?transformerCount) WHERE {
  ?substation a cim:Substation .
  ?substation cim:Substation.VoltageLevels ?voltageLevel .
  ?voltageLevel cim:VoltageLevel.Bays ?bay .
  ?bay cim:EquipmentContainer.Equipments ?transformer .
  ?transformer a cim:PowerTransformer .
}
```
This is slightly different from the one reported by Nikola but very much in the same spirit.

Next Steps: Vlado recommends the good way to approach this is for the agent to use the inferred `cimr:hasPartTransitive` property. Reminding the agent about this inferred property allowed it to immediately fix its mistake in both error runs. A task to address it has been created and planned for this Milestone: [#241 Improve chatbot understanding of inferred properties](https://github.com/statnett/Talk2PowerSystem_PM/issues/241) 

## Obtain rated currents and nominal voltage for a given Substation
Question: Give me the sum of all rated currents in KRISTIAN300ST1, number of equipment items and nominal voltage
Reported by: Arkadiusz
Replicated by: Andrey
Cause of Error: Could not replicate the error- the agent collected information in 4 out of 4 tests with the first try. Possibly affected to variability in performance but could have been fixed by improvements in ontology and tooling since the issue was reported.

Next Steps: Keep in mind and test again later?

## Fails to use inferred properties when helpful/required
Question: Which substations are connected to ARENDAL, by which lines?
Reported by: Vlado
Replicated by: Andrey
Cause of Error: We have examined this problem in detail and confirmed the general unwillingness of the agent to use inferred properties. Current thinking is providing the agent with good cimr:pragmatics instruction on when and why to use inferred properties.

Next Steps: A task to address it has been created and planned for this Milestone: [#241 Improve chatbot understanding of inferred properties](https://github.com/statnett/Talk2PowerSystem_PM/issues/241) 


## Nearly perfect conversation
Question 1: list power plants with their production capacity
Question 2: sum up capacity per region
Question 3: breakdown by plant 
Reported by: Vlado
Replicated by: Andrey
Cause of Error: There is no real error here? Answers the first two questions correctly. If the third question asks for breakdown per substation, it gives it. If the third question is to sum by country, it gives it. It even gave me breakdown by plant (in country) when I asked interpreting "plant" to mean substations because "plant" isn't in the ontology.

```
Here is the breakdown of production capacity by plant and country (in MW):

Finland

HELSINKIG1 to HELSINKIG9: 1,167 MW each
OULU G1, G2, G3: 900 MW each
Norway

ARENDAL 420 G1: 300 MW
ASKER G1, G2: 1,280 MW each
BLAFALLIG1 to BLAFALLIG5: 1,120 MW each
KRISTIANG1 to KRISTIANG4: 1,050 MW each
...
``` 


## Synchronous machines and generating units
Question: Which synchronous machines (and their associated generating units) are in NO1, what are their statuses and electrical values, and what market/scheduling metadata (limits, codes, grouping, type, and aFRR prequalification) are associated with them?
Reported by: Andy and Vlado
Replicated by: Andrey
Cause of Error: This is one of the cimSparql queries. As noted in the log itself and confirmed by me now, the agent successfully manages to answer this very complicated multi-step query. Vlado identified a variation of the question that introduces an error- something to do with error dispatchable units?

Next Steps: working on a task [#131 Fix CimSparql queries/questions to correspond to our sample data](https://github.com/statnett/Talk2PowerSystem_PM/issues/131) that will improve our understanding of how the data we have in Nordic 44 corresponds to the questions in cimSparql. Next steps are to build a dataset that tests the chatbot on an appropriate adaptation of the cimSparql questions so we can get a more formal assessment.
