
2024-11-22: [Spec4CIM-KG#23](https://github.com/Sveino/Spec4CIM-KG/issues/23) project: Use ISO 21597 (ICDD) for "Container" 
CIM needs a "Container" to transfer large CIM models: a zip with a semantic manifest that describes the datasets inside.

There's a standard for that, developed in the AECO industry:
* ISO 21597 Information container for linked document delivery (ICDD)
  * ISO 21597-1:2020 Part 1: Exchange specification
  * ISO 21597-2:2020 Part 2: Link types

In AECO, you need to exchange complex files: BIM (IFC) but also BOM sheets, PDFs, etc etc.
* In addition to payload documents, ICDD has 
* a semantic "index" 
* and other semantic files that describe links between docs
  * or their parts (eg a material sheet linked to a particular building component through its IFC GUID)

<img width="617" alt="Screenshot 2025-05-09 at 08 57 36" src="https://github.com/user-attachments/assets/9de99c01-3eca-4ef9-81ec-6a919bf2dbb2" />

(This standard may also be relevant): CEN/CENELEC 17632 BIM - Semantic Modelling and Linking (SML)
I don't have the standard, but there's a number of papers and presentations about it.
* In https://www.zotero.org/groups/3007408/semantic_bim/library 
Search for "ICDD" finds these (green means we have the paper):

<img width="997" alt="Screenshot 2025-05-09 at 10 13 26" src="https://github.com/user-attachments/assets/e8242214-f495-41eb-956f-8ae4a474e78a" />

* Search for "ISO 21597" finds these

<img width="1000" alt="Screenshot 2025-05-09 at 10 14 23" src="https://github.com/user-attachments/assets/24b4a6f6-f5bd-4d67-bd37-a782d1ceef1c" />

Start with this prez by Manos Argyris (Amberg Group): [A Framework for Producing “Information
Container for linked Document Delivery (ICDD)”](https://linkedbuildingdata.net/ldac2021/files/presentations/LDAC2021_ManosArgyris.pdf) 

But the tagging and scope of that Zotero library can be improved.
Eg we got the paper [Towards a Decentralised Common Data Environment using Linked Building Data and the Solid Ecosystem](https://www.researchgate.net/publication/335947234_Towards_a_Decentralised_Common_Data_Environment_using_Linked_Building_Data_and_the_Solid_Ecosystem) but it doesn't have tag "ICDD" although it discusses ICDD.
And of course, we should research more papers on ICDD.
We need to research:
* How to use DCAT and ICDD together?
* What's the relation between filenames in the zip and graph names?
* What data flow scenarios should be supported (eg if the ICDD includes a full model and an difference model, you need to load and validate the full model, then apply and validate the difference)
Maybe these are great topics for the "BIM-CIM integration" WP.