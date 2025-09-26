# Overview

This page lists requirements for the first phase of BIM-CIM integration in order of immediate to lower priority. It also contains information about technical design by Graphwise to fulfil the requirements.

The list of requirements corresponds to some of the gaps in [BIM-CIM Semantic Interoperability](https://github.com/statnett/Talk2PowerSystem/wiki/BIM%E2%80%90CIM-Semantic-Interoperability). Closing those gaps is required as the components' data for power systems is partly provided in [BIM models](https://github.com/statnett/Talk2PowerSystem/wiki/BIM-data-for-CIM-components).

## Requirements in order of priority

### Immediate Priorities

1. Move the switch model to the IfcElectricalDomain schema - Mock up the switch example
2. Convert all class and attributes in AssetCatalogue to bSDD
3. Convert all relevant class and attributes in Asset to bSDD
4. Align all datatypes and units in CIM to bSDD
5. Use CIM17 for version 0.1 next version will use CIM18
6. CIM4Enterprise Asset.ttl: SPARQL to transform to the format BSDD expects then to JSON
7. Use one Identifier MRID/GUID

### Lower Priorities

8. GeoSPARQL alignment
9. Other ISO/IEC standard alignments with regard to Digital Twins for electrical energy system.
10. Use AAS (concerned with measurement). CIM used for system perspective (what is the capability of the switch to break). AAS used for individual perspective
11. Map IFC to CIM and back
12. This is individual product data - the expectation is that this is shared, but in our case CIM would be the master.

<img width="1335" height="747" alt="bim_cim_bsdd" src="https://github.com/user-attachments/assets/5d9ec016-af20-45ff-a52f-081e1f3d0a8f" />

## Technical Design

<img width="563" height="396" alt="bSDD_technical_design" src="https://github.com/user-attachments/assets/1e87c618-d999-4f6f-b25f-5ffa320986bb" />


## References

[Semantic bSDD: Improving the GraphQL, JSON and RDF Representations of buildingSmart Data Dictionary.](https://linkedbuildingdata.net/ldac2023/files/papers/papers/LDAC2023_paper_1547.pdf)  Alexiev, V.; Radkov, M.; and Keberle, N. In Linked Data in Architecture and Construction (LDAC 2023), Matera, Italy, June 2023. 

https://bsdd.ontotext.com/

https://bsdd.ontotext.com/README.html

https://github.com/Accord-Project/bsdd

https://bsdd.ontotext.com/paper/paper.pdf

https://bsdd.ontotext.com/presentation/presentation.html

[7.4 IfcElectricalDomain - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/ifcelectricaldomain/content.html)

[7.4.2.22 IfcProtectiveDeviceTypeEnum - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/IfcProtectiveDeviceTypeEnum.htm)

https://search.bsdd.buildingsmart.org/uri/buildingsmart/ifc/4.3/class/IfcTransformer

https://search.bsdd.buildingsmart.org/uri/etim/etim/10.0/prop/EF017178

[openBIM for HV Power Transmission - Activity Proposal](https://app.box.com/s/5jx7zhczasfovwf5sc0abnvxjwqu2kad)

<img width="469" height="889" alt="Screenshot 2025-09-12 at 14 06 47" src="https://github.com/user-attachments/assets/7e6d5114-2678-4f95-bbd6-32175963c627" />

Mapping SwitchInfo information into bSDD Dictionary based on - CIM17 model. We just need to create a very basic:
```
IdentifiedObject.mRID
IdentifiedObject.name
IdentifiedObject.description
SwitchInfo.breakingCapaicty
SwithcInfo.ratedCurrent
SwitchInfo.ratedVoltage
```

We should then have two manufacture example:


Hitachi Energy GAS- INSULATED SWITCHGEAR:

<img width="1275" height="556" alt="Screenshot 2025-09-12 at 14 07 57" src="https://github.com/user-attachments/assets/6b88b27b-b67a-4481-a00e-878fb4c23b8a" />

```
IdentifiedObject.mRID = UUID (map to compressed UUID for BIM)
IdentifiedObject.name = "ELK-14, 300 kV"
IdentifiedObject.description
SwitchInfo.breakingCapaicty = 63 kA
SwithcInfo.ratedCurrent = 4000 A
SwitchInfo.ratedVoltage = 300 kV
```

### IfcSwitchingDevice 4.3.2


```
TYPE IfcSwitchingDeviceTypeEnum = ENUMERATION OF
	(CONTACTOR
	,DIMMERSWITCH
	,EMERGENCYSTOP
	,KEYPAD
	,MOMENTARYSWITCH
	,RELAY
	,SELECTORSWITCH
	,STARTER
	,START_AND_STOP_EQUIPMENT
	,SWITCHDISCONNECTOR
	,TOGGLESWITCH
	,USERDEFINED
	,NOTDEFINED);
END_TYPE;
```

```
ENTITY IfcSwitchingDevice`
 SUBTYPE OF (IfcFlowController);
	PredefinedType : OPTIONAL IfcSwitchingDeviceTypeEnum;
 WHERE
	CorrectPredefinedType : NOT(EXISTS(PredefinedType)) OR
 (PredefinedType <> IfcSwitchingDeviceTypeEnum.USERDEFINED) OR
 ((PredefinedType = IfcSwitchingDeviceTypeEnum.USERDEFINED) AND EXISTS (SELF\IfcObject.ObjectType));
	CorrectTypeAssigned : (SIZEOF(IsTypedBy) = 0) OR
  ('IFC4X3_DEV_adaadc86.IFCSWITCHINGDEVICETYPE' IN TYPEOF(SELF\IfcObject.IsTypedBy[1].RelatingType));
END_ENTITY;
```


```
ENTITY IfcSwitchingDeviceType
 SUBTYPE OF (IfcFlowControllerType);
	PredefinedType : IfcSwitchingDeviceTypeEnum;
 WHERE
	CorrectPredefinedType : (PredefinedType <> IfcSwitchingDeviceTypeEnum.USERDEFINED) OR
 ((PredefinedType = IfcSwitchingDeviceTypeEnum.USERDEFINED) AND EXISTS (SELF\IfcElementType.ElementType));
END_ENTITY;
```

#### Property sets:
[7.4.4.69 Pset_SwitchingDeviceTypeCommon - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/Pset_SwitchingDeviceTypeCommon.htm)

[7.4.4.70 Pset_SwitchingDeviceTypeContactor - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/Pset_SwitchingDeviceTypeContactor.htm)

[7.4.4.71 Pset_SwitchingDeviceTypeDimmerSwitch - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/Pset_SwitchingDeviceTypeDimmerSwitch.htm)

[7.4.4.72 Pset_SwitchingDeviceTypeEmergencyStop - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/Pset_SwitchingDeviceTypeEmergencyStop.htm)

[7.4.4.73 Pset_SwitchingDeviceTypeKeypad - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/Pset_SwitchingDeviceTypeKeypad.htm)

[7.4.4.74 Pset_SwitchingDeviceTypeMomentarySwitch - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/Pset_SwitchingDeviceTypeMomentarySwitch.htm)

[7.4.4.75 Pset_SwitchingDeviceTypePHistory - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/Pset_SwitchingDeviceTypePHistory.htm)

[7.4.4.76 Pset_SwitchingDeviceTypeSelectorSwitch - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/Pset_SwitchingDeviceTypeSelectorSwitch.htm)

[7.4.4.77 Pset_SwitchingDeviceTypeStarter - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/Pset_SwitchingDeviceTypeStarter.htm)

[7.4.4.78 Pset_SwitchingDeviceTypeSwitchDisconnector - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/Pset_SwitchingDeviceTypeSwitchDisconnector.htm)

[7.4.4.79 Pset_SwitchingDeviceTypeToggleSwitch - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/Pset_SwitchingDeviceTypeToggleSwitch.htm)

#### Quantity sets:
[7.4.5.21 Qto_SwitchingDeviceBaseQuantities - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/Qto_SwitchingDeviceBaseQuantities.htm)

#### Property enumerations:
[7.4.8.44 PEnum_SwitchDisconnectorType - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/PEnum_SwitchDisconnectorType.htm)

[7.4.8.45 PEnum_SwitchFunctionType - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/PEnum_SwitchFunctionType.htm)

[7.4.8.46 PEnum_SwitchingDeviceEmergencyStopType - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/PEnum_SwitchingDeviceEmergencyStopType.htm)

[7.4.8.47 PEnum_SwitchingDeviceKeypadType - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/PEnum_SwitchingDeviceKeypadType.htm)

[7.4.8.48 PEnum_SwitchingDeviceMomentarySwitchType - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/PEnum_SwitchingDeviceMomentarySwitchType.htm)

[7.4.8.49 PEnum_SwitchingDeviceToggleSwitchType - IFC 4.3.2 Documentation](https://ifc43-docs.standards.buildingsmart.org/IFC/RELEASE/IFC4x3/HTML/lexical/PEnum_SwitchingDeviceToggleSwitchType.htm)

