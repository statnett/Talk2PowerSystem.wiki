Started in [Talk2PowerSystem#17](https://github.com/statnett/Talk2PowerSystem/issues/17)
- [Demo1](Demo1) had 5 questions
- For Demo2, we target 10 more questions 

# Q2.1 Count by Type
> list all resource types in model (what is there?)

Paraphrases:
- what data do you have?
- what data is there?
- count resources by type
- show how many resources are there by class

Variations:
- list only part of the class hierarchy, 
  eg "count PSRs by type" or "count identified objects by type"

Notes:
- Use `sesame:directType` to list only leaf-level (concrete) classes
- Would be nice to have this in UI: click on count to get a list of those objects (drill-down or follow-up)
- Models are represented by named graphs but we won't tackle this until later in the project.
  So for this iteration we just work with all data

# Q2.2 List by Type
> list all resources of a certain type in model

Variations:
- List resources of N given types
- List resources by super-class vs direct class only
- List resources by class and filter by property - ex. "List all analogs / measurements / timeseries of type active power". Clarifications: List all Analogs that have Measurement.measurementType equal to ThreePhaseActivePower
```
PREFIX cim: <http://iec.ch/TC57/2013/CIM-schema-cim16#>
SELECT ?analog ?measurementType {
    ?analog a cim:Analog;
            cim:Measurement.measurementType ?measurementType.
    FILTER(?measurementType = "ThreePhaseActivePower")
}
```
- List resources by class and filter by multiple properties - ex "List all analogs / measurements / timeseries of type active power in substation Oslo". Clarifications: List all Analogs that have Measurement.measurementType equal to ThreePhaseActivePower and are contained in Substation with IdentifiedObject.name Oslo. "contained" means the containment og the PowerSystemResource that the Analog is referencing. Might not have sufficient data in Nordic44, since the Analog are not contained in Substations, but seems to be related to EnergyCongestionZone.
- List resources by class and filter by name (including and/or excluding some infix) - ex "List all synchronous machines that has "M1" or "M2" in the name, but not "300"". Clarifications: Get the IdentifiedObject.name of all SynchronousMachine. On the names, do "advanced" filtering with OR and NOT. Much information is in the name of the objects, so would be nice to be capable of advanced filtering based on the name. Statnett imagine users navigating in all out 77k Analogs using search on text. However, the example given here is using SynchronousMachine.

Notes:
- Show mRID (with link being the URL), name, direct type
- Apply a default limit (eg 100) if no other limit is provided

# Q2.3 Resources Within Area
> filtered list of resources, where filter is a form of area division (schedule resource, bidding area, region...)

Clarifications needed:
- Picking the right area depends on clarifying [Areas and Zones](Areas-and-Zones)
- If a resource (eg `ConnectivityPoint, PowerTransformer`) doesn't have a link to an area, do we somehow use its relations to figure out its area?
  Or that is out of scope?
  - For this to work on our internal models, it is very often necessary to follow the containment hierarchy (equipment -> bay -> voltagelevel -> substation) to find the relation to an area.
- If numerous resources can be associated with an area (eg a Substation and all its parts), do we limit to only the top-level resource?
  - OK to limit to top-level resource unless the user asked for a specific type, in which case you probably have to dig further down to find e.g. BusbarSections.

Variations:
- List resources filtered by Type and Within Area
- Count resources by Type and Within Area
- List all \<RESOURCE\> \<CARDINAL_DIRECTION\> of \<LOCATION\> - ex "List all substations north of Trondheim". Clarification: Position of Substation is modeled via cim:PositionPoint and cim:Location.

# Q2.4 Measurements by Type and Equipment
> find all measurements of a certain type (analog or digital) (Active power, voltage, current ... ) for generator/AC line/power transformer end

- This overlaps with [Demo1 Q1.5 Measurements](Demo1#q15-measurements).
- Nordic44 only has Analog measurements about EnergyCongestionZone
- If that will remain so, we only need to add the "by type" part

# Q2.5 Short Lines (Obvious errors)
> find lines where the length is significantly shorter than the distance between stations to find obvious errors in the model, visualize in map.

Unlike the others, this question requires special clarifications, so we may even discuss it in a separate task
- Part of [Demo0](Demo0) is pretty complete map [locations-show.html](https://rawgit2.com/statnett/Talk2PowerSystem/main/demo1/img/locations-show.html) (added 2025-03-06) of substations and lines.
  We can use it to
  Andy and Svein, 
- ~What is "openable fault"?~ A machine-translation problem, fixed.
- How do we define length and distance, is it by geographic coordinates? Distance between stations is by coordinates, length can be found on `Conductor.length` I believe.
- Why do we need "length" of lines, isn't it enough to check the start and end coordinates (of the first and last segment)?
  - The length property is used for some electrical calculations, and needs to be accurate. For many models, the individual segments don't have coordinates unfortunately.
- How accurate are the coordinates and line segments? Eg there are 2 parallel lines Helsinki-Oulu, 
  and one is shown with small right-angle segments (see below): I doubt these exist in reality
  - There are parallel lines and their configuration can be quite complicated (see second image below), but the Helsinki example looks unrealistic to me. For the purposes of answering questions like "how long is the line", I think it's OK to traverse one of the possible paths through the line segment graph.
  - Can't answer for Nordic44, but all our internal models have very accurate placement of stations.

![Nordic44 on a map](https://github.com/user-attachments/assets/7d40b637-3cf0-4f96-aa13-d434c6be1f16)
![Line with multiple ACLineSegment](https://github.com/user-attachments/assets/ea6d2c32-3dcb-4172-bf24-670706774430)


# Q2.6 Lines Crossing BiddingZones
> list AC and DC lines that traverse "adjacent bidding zones"

- This overlaps with [Demo1 Q1.4 AC Lines Crossing SubGeographicalRegions](Demo1#q14-ac-lines-crossing-subgeographicalregions).
- It also depends on [Connection Questions](Connection-Questions)

# Q2.7 Calculate Operational Limits
> for one of those lines, look up all relevant operational limit sets (not only for the AC Line, but also including end-components on each side) and compute the resulting limit

This question has several parts, and each one needs to be elaborated:
- "for one of those lines": the lines can be selected by any method, so this needs to be handled as a follow-up question in the conversation.
  But not the usual LLM follow-up where we rely on LLM's memory: instead we need to:
  - Save the full and precise result-set from the previous question
  - OR issue the previous question as a subquery
  - OR issue the two queries in sequence, and use VALUES to pass the first result-set into the second query
- "relevant operational limit sets": how do you define "relevant"?
  - Several options: List the OperationalLimitTypes you find and ask the user to follow-up with which one(s) they want, or just make a decision and tell the user which one was used.
- "but also including end-components on each side": Lines only have Segments. Do you mean components (equipments) in the connected substations (eg Switches/Breakers), or something else?
  - Yes. For many purposes, users consider the switchgear (Bay components like switches and current transformers) at either side of the `cim:Line` to be part of the line. I think the more interesting point here is that there are often several possible interpretations and the system needs to communicate how it decided to interpret any ambiguity, and be able to retry if the user asks for a different interpretation.
  - This was central to the original request this example question was based on, as the analyst wanted to know whether switchgear caused bottlenecks in the transmission system.
- "compute the resulting limit": how to compute, is it sum, some other operation, or depends on limit kind?
  - This question was probably a bit unclear, I implicitly meant CurrentLimit. (See above about asking for clarification.)
  - CurrentLimits are computed through some formulas depending on the connectivity. If the components are attached in series ("like a string of christmas lights") you just select the smallest number. For the other case, you need to consider `r` and `x` to compute how the current is distributed between parallel segments. I think it could be easier to export the relevant entities and call an external function like `computeCurrentLimit(startComponent, endComponent, components, limitType)`.