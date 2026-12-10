Current status: Apr 2026

## Introduction

This document describes the Dissemination, Communication, Exploitation and Sustainability aspects of the project.
They are important to ensure the impact and sustainability of the development efforts.

- **Dissemination**: write joint research papers, attend scientific conferences
- **Communication**: write blog posts, attend trade events
- **Exploitation**: work with Statnett application owners and end-users to make the project results more usable and reusable in day-to-day work
- **Sustainability and Proliferation**: work with other electrical enterprises to attract them for joint exploitation and development
- **Research Proposals**: research appropriate funding calls, build appropriate consortia, write research proposals.
  - Also work towards securing GPU funding for joint training/fine-tuning of an electrical-CIM specific LLM.

This is a living document that will evolve with the project.
It tracks ideas and actions, organized around a Timeline of monthly activities:

- **Actual**: We provide as much information as possible (links to call for papers, presentation, recording, etc)
- **Planned**: Clearly marked TODO; the timing of future activities can change multiple times

[Exploitation and Sustainability](https://github.com/statnett/Talk2PowerSystem_PM/wiki/Exploitation) are covered in a separate confidential document.

### Call for Collaboration

Statnett and Graphwise are looking for collaboration with other electrical enterprises!
We can adapt the CIMon chatbot for your needs, 
and develop it further together by 
expanding the Q&A dataset, adding more tools, and training it on more electrical ontologies.

<img src="img/Join-Talk2PowerSystem-NO.png" width="200"/>
<img src="img/Join-Talk2PowerSystem-FR.png" width="200"/>
<img src="img/Join-Talk2PowerSystem-CH.png" width="200"/>
<img src="img/Join-Talk2PowerSystem-US.png" width="200"/>

### Project Materials

* [Graphwise: Semantic Digital Twins Use Case](https://graphwise.ai/semantic-digital-twins/)
* [CIMon Chatbot](https://cim.ontotext.com/chat/): ask your own questions. See technical details in the "Components" page
* [Talk2PowerSystem Promo Video](https://graphwise.ai/demo-area/talk-to-power-system/): explanation/motivation video
* [CIMon Demo Video](https://drive.google.com/open?id=18qvktsA4cBH-KImieIsVVgdfxJwkJxpz&usp=drive_fs): actual interaction with the bot (with subtitles)
* [CIM GraphDB repository](https://cim.ontotext.com/graphdb/?repositoryId=cim) (semantic database) with public data (Nordic44 for TSO and Telemark120 for DSO)
* [Talk2PowerSystem Project wiki](https://github.com/statnett/Talk2PowerSystem/wiki/) including:
  * [Repositories related to the project](https://github.com/statnett/Talk2PowerSystem/wiki/Related-Repositories)
  * [KGQA Corpus Generation](https://github.com/statnett/Talk2PowerSystem/wiki/KGQA-Corpus-Generation)
  * [Evaluation Results](https://github.com/statnett/Talk2PowerSystem/wiki/Evaluation-Results)

## Dissemination

Scientific contributions:
- Vladimir Alexiev, Aleksis Datseris, Neli Hateva, Andreas Kimsas, Svein Harald Olsen, Andrey Tagarev, Nikola Tulechki.
  CIMon (Talk2PowerSystem): Democratizing Power System Analytics via Generative AI.
  Draft (work in progress), Apr 2026.
- Arkadiusz Chadzynski, Svein Harald Olsen.
  CIM-sala-BIM: Aligning High-Voltage Electrical CIM with bSDD for Interoperable BIM Workflows.,
  Draft (work in progress), Apr 2026.
  <!-- Abstract: This article presents a method for aligning the high-voltage electrical Common Information Model (CIM) with Building Information Modelling (BIM) stan- dards using the buildingSMART Data Dictionary (bSDD) for the purpose of constructing complex, interoperable, and multi domain digital twins. We de- veloped transformations of CIM ontology classes and properties to bSDD using SPARQL to match this dictionary format and address the problem of lack- ing standardised semantics for high-voltage electrical systems in BIM. Rele- vant transformations are coordinated within the Python utility responsible for data retrieval, deduplication, and unit of measure mappings via REST APIs. Transformation of CIM form UML to Resource Description Framework Schema (RDFS) and Ontology Web Language (OWL) was a prerequisite to transforma- tions of CIM to bSDD allowing us to publish the dictionary on the buildingSMART portal and, in this way, make it available to use within BIM software without altering both standards. Described methodology adheres to the Find- able, Accessible, Interoperable, and Reusable data principles, ensuring lifecycle- consistent data across heterogeneous applications and standards that otherwise would remain siloed within the respective domains or require replication and duplication. -->

## Communication

Participation in events, and blog posts about the project (we planned quarterly posts, but the frequency is significantly greater).
- TODO: Post more blogs from the series on GraphDB TTYG by Graphwise partners
- TODO: Present at Siemens Energy "Data over Data" webinar

### Mar 2025

- [Project kickoff Blogpost](https://graphwise.ai/news/graphwise-statnett-project-kicks-off/). Graphwise website, 19 Mar 2025.
  [LinkedIn 1](https://www.linkedin.com/posts/valexiev_graphwise-statnett-llm-project-kicks-off-activity-7308401426005655553-1Ply),
  [LinkedIn 2](https://www.linkedin.com/feed/update/urn:li:activity:7308221425729863680/),
  [Twitter](https://x.com/valexiev1/status/1902631624233156842)
- [Advanced Analytics: Enhancing real-time decisions making in Power Systems operation, through advanced data-driven insights algorithms to improve better precision and efficiency](https://docs.google.com/presentation/d/1I6qqQXYvZQlxsUe3rcMV589a4bXV5JWn).
  Svein Olsen. SmartGrid Technical Forum (SGT25). The Hague, Netherlands, 18-20 Mar 2025. Statnett presented the project.
- EDF's RDF Community Workshop. Nikola Tulechki. EDF, Paris, 27 Mar 2025.
  Graphwise attended this whole-day workshop and presented the project, with a view of attracting EDF as a collaborator.

### Apr 2025

- [Statnett-LLM project: Talk2PowerSystem](https://docs.google.com/presentation/d/1VX6ea3uqqj7jint_H7dBcJrYWqyqBio4-RVam4tozEY/edit). Vladimir Alexiev and Neli Hateva. Graphwise LastFriday meeting, 25 Apr 2025
  * Abstract: Electricity is one of the early domains to use semantic technologies (starting in the 1990s). The IEC electrical CIM and ENTSO-E CGMES are comprehensive UML models of the electrical enterprise, from which RDFS/OWL ontologies and SHACL shapes are derived. They are the foundation of managing the electrical grid (Transmission System Operators), distribution (Distribution System Operators) and markets.
  Statnett is the Norwegian TSO and a leader in applying and extending CIM/CGMES. They have been using GraphDB (and we have been working on electricity) for about 5 years.
  The Talk2PowerSystem project aims to "democratise power system analytics" by enabling Natural Language Querying (NLQ) over electrical KGs through SPARQL (and later GraphQL) generation, and related use cases such as integration with their enterprise systems, time-series processing, code generation for power system analytics libraries, etc. We are creating a comprehensive Q&A dataset for electricity, and will likely store it in RDF (e.g. by extending the QADO ontology). We are currently working with OpenAI models, but also plan to work with local LLMs, and perhaps train an Electricity-specific model.
  The project started in Feb 2025 and will continue until Mar 2026. Significant dissemination is planned (blogs but also research papers). We hope to continue it with large-scale EU funded projects, and extend it in other electrical enterprises, such as the Swedish TSO and EDF (largest French producer).

### May 2025

- 4 slides from the above presentation were presented by Graphwise president Atanas Kiryakov at the [Knowledge Graph Conference 2025](https://docs.google.com/presentation/d/1HjuO77pSiz2NhNjVA01Iit092d3Ex9GZ4QGASFp0ZlY/edit?slide=id.g3501ef98cd1_0_70#slide=id.g3501ef98cd1_0_70) (New York) and [Data Summit Boston 2025](https://docs.google.com/presentation/d/1q2_XnHY88tw0nYIQ9d4M7CUueu3ESegbNEWjEL6npIo/edit?slide=id.g304fb1da37f_0_134#slide=id.g304fb1da37f_0_134)
- [Supercharge Enterprise GenAI Applications with TTYG 2.0](https://graphwise.ai/blog/supercharge-enterprise-genai-applications-with-ttyg-2-0/) by Graphwise partner Zenia Graph.
- [How Talk-To-Your-Graph Transforms AI-Powered Knowledge Retrieval](https://graphwise.ai/blog/how-talk-to-your-graph-transforms-ai-powered-knowledge-retrieval/): about Enterprise Knowledge’s collaborative experience with GraphDB and its Talk to Your Graph interface. 27 May 2025
- [LinkedIn Post](https://www.linkedin.com/posts/valexiev_cim-cgmes-activity-7328810157604229121-yOFM) about ontology cleanup work:
  * As part of "Talk2PowerSystem" project of Statnett SF, we at Graphwise are giving the ENTSO-E/IEC (International Electrotechnical Commission) electrical #CIM and #CGMES ontologies some very deep clean & wash.
  * See https://github.com/statnett/Nordic44/issues , https://github.com/sveino/Inst4CIM-KG/issues for details.

### Jun 2025

- Presentation at CIM IEC TC57 meeting, EDF R&D, Paris-Saclay, 6 June 2025. Vladimir Alexiev and Svein Harald Olsen. [Talk2PowerSystem: Democratizing power system analytics](https://docs.google.com/presentation/d/1HjuO77pSiz2NhNjVA01Iit092d3Ex9GZ4QGASFp0ZlY/edit).
- [Blog: Ontology Simplification for LLM](https://github.com/statnett/Talk2PowerSystem/wiki/Blog-Ontology-Simplification-for-LLM). Vladimir Alexiev.
- [Practical Approach to Leveraging IoT Data in Energy Sector](https://graphwise.ai/practical-approach-to-leveraging-iot-data-energy-sector/): shares insights from Tietoevry’s collaborative experience with GraphDB and its Talk to Your Graph interface provided by Graphwise. 20 June 2025
- [Blog: Using Semantic Reasoning to Help LLM with SPARQL Generation in Electrical CIM](https://github.com/statnett/Talk2PowerSystem/wiki/Blog-Using-Semantic-Reasoning-to-Help-LLM-with-SPARQL-Generation-in-Electrical-CIM)
- The Graphwise Last Friday webinar on 27 June 2025 presented 3 aspects of the project to the whole company, with a potential audience of over 200 people:
  * Q&A generation for NLQ evaluation
  * Ontology Simplification for Easier NLQ
  * Using Semantic Reasoning to Help LLM with SPARQL Generation in Electrical CIM
- [Project presentation at CORESO](https://drive.google.com/file/d/1ESudm23i6h4zOLPUBIoj11GzPdMQ75J1/view). Svein Olsen, 26 June 2026. 28 slides.
  There are 2 major RCCs that may be interested to join the project

### Jul 2025

- [Blog: Trying ChatGPT for Electrical CIM Data Validation](https://github.com/statnett/Talk2PowerSystem/wiki/Blog-Trying-ChatGPT-for-Electrical-CIM-Data-Validation). Vladimir Alexiev, Jul 2025

### Aug 2025
- Mid-term Project Public Webinars. Below are links to presentations, and we’re working on publishing the recordings and transcripts as well.
  - [IEC CIM Fundamentals](https://drive.google.com/file/d/1MJvHWVRvSYKkepudh9Eh2uHAiG661naY/view). Svein Olsen. Oslo, Norway, 21 Aug 2025. 66 slides. [Recording](https://drive.google.com/open?id=1gKLqgz77i-oZEwfmOAK_zlo6Nn1bLvlH)
  - [Knowledge Graph and LLM Fundamentals](https://docs.google.com/presentation/d/1UmLg_3GXuTtUw1hGMiUJ1_EJP9MLu2zOHeCO8Di7Ukc/edit). Arkadiusz Chadzynsky, Vladimir Alexiev, Helmut Nagy. Manchester, Sofia, Vienna, 21 Aug 2025. 74 slides. [Recording](https://drive.google.com/open?id=19GWW8lbu-KjMFHGAgpzn-pEZqsW3oYJ5)
  - [Talk2PowerSystem Executive Summary](https://docs.google.com/presentation/d/1vk1yMV4CZfip0dKOFxKZbtlaxgAZ_WCIhj9_gkGHleo/edit). Andreas Kimsas. Oslo, Norway, 25 Aug 2025. 14 slides. [Recording](https://drive.google.com/open?id=1vXM5qy4k6e7AawjhZEUpThVD8TfTALfg)
  - [Talk2PowerSystem Detailed Project Presentation](https://docs.google.com/presentation/d/1b5tH1rLoiTrKaZ2BrSIEO-7a71nr4CWb1HO49A3jtTI/edit). Vladimir Alexiev, Andrey Tagarev, Nikola Tulechki, Arkadiusz Chadzynski. Sofia, Bulgaria, 21 Aug 2025. 100 slides. [Recording](https://drive.google.com/open?id=1EKLWpEPPqw7WHTs7mLfQDxWvl2sLu9xQ)
- [Efficient Discovery of Identifiers with the Autocomplete Tool in Graphwise GraphDB](https://graphwise.ai/blog/efficient-discovery-of-identifiers-with-the-autocomplete-tool-in-graphwise-graphdb/).
  Graphwise blog post. Andrey Tagarev, 29 Aug 2025.
  This tool was pioneered by the Talk2PowerSystem project and is now part of GraphDB’s "Talk to Your Graph" toolbox.
- [Tilpasser kraftsystemdata for å kunne bruke naturlig språk i KI-agentene](https://www.europower.no/digitalisering/tilpasser-kraftsystemdata-for-a-kunne-bruke-naturlig-sprak-i-ki-agentene/2-1-1865369). Europower.no interview, Andreas Kimsas. 30 Aug 2025.
  This is a Norwegian newspaper for the power industry, and most companies in the industry subscribe to it.
  It helps to raise awareness about the project to other Norwegian companies.

### Sep 2025
- [The Power of Model Context Protocol: Using Natural Language to Query GraphDB](https://graphwise.ai/blog/the-power-of-model-context-protocol-using-natural-language-to-query-graphdb/). Sava Savov. Graphwise blogpost, 4 Sep 2025

### Oct 2025

- [Talk2PowerSystem presentation](https://docs.google.com/presentation/d/1ktXSCo3akYUnZH2ZKGs8CfpmnMWYtnui) at [Digitization in the Automation Domain](https://nfea.no/arrangementer/digitalization-in-the-automation-domain-2025/).
  Svein Olsen. Oslo, Norway, 22-23 Oct 2025.
- [Talk2PowerSystem: Power System data to the people](https://drive.google.com/open?id=1rrd53d9tnDKiVxW6q_fyDrVX9NumX_Ec&usp).
  Machine Learning Forum (ML-Forum).  Olav Westeng Alstad and Andreas Kimsas, Trondheim, Norway, 22 Oct 2025.
- [Blog: Using Double Optional to Select Preferred Value in SPARQL](https://github.com/statnett/Talk2PowerSystem/wiki/Blog-Using-Double-Optional-to-Select-Preferred-Value-in-SPARQL).
  Vladimir Alexiev, 29 Oct 2025
- Presented at NorwAI initiative (Statnett is a member: its representative is from the Data Science department. Contact: Till Lech from SINTEF (NorwAI innovation manager)

### Nov 2025
- [Blog: Mapping Electrical Resources with GeoSPARQL](https://github.com/statnett/Talk2PowerSystem/wiki/Blog-Mapping-Electrical-Resources-with-GeoSPARQL).
  Nikola Tulechki, 7 Nov 2025

### Feb 2026

- Demo of CIMon chatbot, [NATO Innovation Continuum](https://www.act.nato.int/activities/innovation-continuum/) Spark event. Nikola Tulechki. GATE Big Data Institute (Sofia), 24 Feb 2026.
  Generated organic interest with 100 defence IT people because the chatbot works on critical infrastructure data, and because of the complexity of the data.

### Mar 2026
- [Talk2PowerSystem: democratizing the use of power system models](https://drive.google.com/file/d/14_ki2koPHQJdWrfQHQp6aEM3ShvkfbpC/view): How Statnett can use natural language in AI agents. Andreas Kimsas.
  [The Power Industry AI Conference](https://ki.europower.no/) (in Norwegian). 17 March 2026, Vulkan Arena, Oslo
- [Implementing Large Language Models to Empower Operators to Understand Complex Scenarios and Make Trusted Decisions](https://docs.google.com/presentation/d/1NyC7Q7gflezKSJbeobbVwdHf6g1xOsc6):
  Talk2PowerSystem: Knowledge Graph + CIM: Enabling Explainable Grid Intelligence.
  [Smart Grid Technical Forum](https://smartgrid-forums.com/). 25 March 2026. Svein Olsen.
- [Talk to Power System promotion video](https://drive.google.com/file/d/1iVafDTKyv5eFcPRIzMUJ_6XWKFxdRDqd/view). Innovation showcase: Semantic Digital Twins.
  Graphwise Marketing, 20 Mar 2026

<img src="img/CIMon-video-EMS-control-room.png" width="900"/>

### Apr 2026

- [Advancing Power System Analysis with AI and Semantic Data](https://graphwise.ai/blog/advancing-power-system-analysis-with-ai-and-semantic-data/).
  Vladimir Alexiev, Nikola Tulechki. Graphwise blog post, April 27, 2026. Main takeaways:
  - Natural language replaces complex manual SPARQL queries
  - Simplified ontologies make LLMs significantly more accurate
  - Semantic shortcuts collapse deep data hierarchies reliably
  - GeoSPARQL adds spatial context and map-based visualization
- [From Data Models to Knowledge Systems: Reasoning and Versioning in CIM](https://docs.google.com/presentation/d/1FtfFdgcvEjxaVyirl8nPb3AUBuPirshI/edit).
  Svein Harald Olsen and Vladimir Alexiev.
  [CIM User Group meeting](https://ucaiug.org/past-ucaiug-events/cimug-cologne-germany-2026/) Germany (CIMug).
  30 Apr 2026, Cologne, Germany

### May 2026
[Talk2PowerSystem: Democratizing Power System Analytics via Generative AI](https://graphwise.ai/event/talk2powersystem-democratizing-power-system-analytics-via-generative-ai/):
Talk2PowerSystem final project webinar (CIMon results). Live Demo. Expert Panel with PNNL & Siemens Energy.
21 May 2026, online (and available on demand).

Speaker lineup:

<img src="img/CIMon-final-webinar-lineup.png" width="600"/>

Final Webinar:

* [Talk2PowerSystem Project Introduction, CIM, Knowledge Graphs & LLMs](https://docs.google.com/presentation/d/1wPPvjVB_GWS5OrFHVAdU7U4AU26N-rLFxvOWYnunUbA?usp=drive_fs). Andreas Kimsås, Svein Harald Olsen, Vladimir Alexiev
* [CIMon Demo Video](https://drive.google.com/open?id=18qvktsA4cBH-KImieIsVVgdfxJwkJxpz&usp=drive_fs). Nikola Tulechki
* [Talk2PowerSystem Technical Deep Dive](https://docs.google.com/presentation/d/1rQ36hlN-N43hRqquaVrG3Wlf0AVeDIVTQcy02tA1m08?usp=drive_fs). Can LLMs answer complex power system questions? Vladimir Alexiev, Neli Hateva, Andrey Tagarev.
* [CIM-based Data Agents for Interoperability](https://drive.google.com/file/d/1856fsrS2voFZ9q8nj9wD-2i4hunNdqlI/view?usp=sharing). Enabling Control Room AI Applications with CIM and Graph Databases. Alexander Anderson, PNNL
* From FAIR to Enterprise Knowledge Graphs over a Data Mesh. Alexander Garcia-Castro, Siemens Energy (presentation and recording are not available yet)
* [Talk2PowerSystem Final Webinar Q&A Session](https://docs.google.com/document/d/1aVrPGbxD9fJNHu1pF7-1usOZIgCQ943rg2LhAD8DmMg/edit?usp=sharing)
* [Talk2PowerSystem Final Webinar Recording](https://graphwise.ai/event/talk2powersystem-democratizing-power-system-analytics-via-generative-ai/): available on demand after registration

Background materials:

* [Connecting Minds: AI Use Cases to Bridge Power Systems and Large Language Models for Practical Applications](https://www.pnnl.gov/main/publications/external/technical_reports/PNNL-38003.pdf)  (PNNL-38003, May 2025): Compilation of 20 high-impact use cases of LLMs for planning, operations, and asset management.
* [cim-graph](https://pypi.org/project/cim-graph/) on PyPI, [PNNL-CIM-Tools/repositories](https://github.com/orgs/PNNL-CIM-Tools/repositories): PNNL open-source repositories for working with CIM model data

# Sep 2026
- [Talk2PowerSystem: A Graph-RAG AI Agent for Engineers Working with CIM Data](https://players.brightcove.net/2299575722001/experience_6aabc998809135dafc296397/share.html?videoId=6405189610112).
  Svein Harald Olsen, Barbara Barzycka
  Statnett TechDays, Sep 2026
