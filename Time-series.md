Tasks: [#59](https://github.com/statnett/Talk2PowerSystem_PM/issues/59) and
[#101](https://github.com/statnett/Talk2PowerSystem_PM/issues/101)

# Relevant Data Items

@Sveino defines de following :

I suggest that we get the following time series for Nordic44:
- **Data range:**
  All data is ranging from 2015-01-01H00:00 CET until the full date prior to export.
- **Data resolution:**
  Minimum hourly resolution, but for the data that is available on higher resolution we would like to get it on 15-minutes

BiddingZone (Elspot): NO1, NO2, NO3, NO4, NO5, SE1, SE2, SE3, SE4, FI1, DK1 (DKW), DK2 (DKE), GB, DE_AT_LU (Germany), NL.
Data items
- Forward market prices [€/MWh]
- Schedule Production [MWh]
- Schedule Consumption [MWh]
- Schedule Net Exchange [MWh]

Bidding Zone: NO1, NO2, NO3, NO4, NO5, SE1, SE2, SE3, SE4, FI1, DK1 (DKW), DK2 (DKE)
- Frequency Reserve FCR price D-1 and D-2 [€/MW]
- Frequency Reserve FCR Volum D-1 and D-2 [MW]
- Balance market (mFRR) **_Imbalance_** price [€] per 15-min
- Balance market (mFRR) **_Up_** price [€] per 15-min
- Balance market (mFRR) **_Down_** price [€] per 15-min
- Balance market (mFRR) **_Up_** volum [€] per 15-min
- Balance market (mFRR) **_Down_** volum [€] per 15-min

Min, Max and Average per day and month

**Bidding zone area exchange**
Active Power [MW] and Reactive Power [MVar] for all (need to add the new one)
- area SE3, HVDC link SE3-FI
- area SE3, HVDC link SE3-DK1
- area NO2, HVDC link NO-DK
- area NO2, HVDC link NO-NL
- area NO4, exchange NO-FI
- area NO4, exchange NO-RU
- area FI1, HVDC link FI-SE3
- area FI1, HVDC link FI-RU
- area FI1, HVDC link FI-EE
- area FI1, exchange FI-NO
- area SE4, link SE4-DK2
- area SE4, HVDC link SE-DE
- area SE4, HVDC link SE-PL

**Actual**
Would like to get this per Bidding Zone - but most likely it can be per country
Min, Max and Average per hour, day and month [MW]
- Production Nuclear, Hydro, Heat, Wind, other
- Consumption
- Net exchange
- Import/export per BiddingZone boarder

**Reservoir level**
per Norwegian BiddingZone in MWh per week
