Electrical CIM is a complex ontology that can represent the complete electrical enterprise, including generation, transmission, distribution, client operations, asset management, market info and operations. One of the basic ontology modules (profiles) is about Equipment. It models Equipment (conducting and non-conducting) and Equipment Containers such as 
- Electrical transformation `Substations` being buildings that hold subcontainers and ultimately `Equipments` such as `PowerTransformers`, `Switches` (`Breakers` and `Disconnectors`), `Busbars`, etc
- `Bays` and `VoltageLevels`, which are optional subcontainers of substations
- Lines, which are considered containers of individual ACLineSegments

Equipments have Terminals (most often 2, but sometimes multiple or even 1). 
- Terminals are not connected directly but through `ConnectivityNodes` that allow more than binary connections to be expressed.

Thus a query like "List all substations that are connected via an AC-line to substation XYZ" becomes very complex, and unfeasible for an LLM to generate.

We have used standard OWL2 RL rules to add inferred relations, which make the task much easier:
- Subproperty (union) to express general parthood
- Transitive closure to express parthood to any level
- Property paths to express connection between equipments through Terminals and `ConnectivityNode`; and between containers through their parts

This makes the query 3x simpler and allows the LLM to generate it confidently.
It was also important to describe (document) the derived properties well, to allow the LLM to discover them and use them.
This is a great case showcasing the benefits of using semantic reasoning to make a KG easier to use, therefore making the LLM's task easier.

The wiki page [Inference](https://github.com/statnett/Talk2PowerSystem/wiki/Inference) explains this in more detail.