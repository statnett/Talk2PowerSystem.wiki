
Tasks
- https://github.com/statnett/Talk2PowerSystem_PM/issues/117 Provide competence questions for timeseries (Iteration 1)
- https://github.com/statnett/Talk2PowerSystem_PM/issues/155 Add to QA dataset: Timeseries questions from Iteration 1
- https://github.com/statnett/Talk2PowerSystem_PM/issues/237 UI to send "X-User-Datetime" header (to know the current time and local timezone)
- https://github.com/statnett/Talk2PowerSystem_PM/issues/282 Evaluation over timeseries Q&A dataset

# Timeseries in RDF vs Cognite

TODO

"Arendal 132kV Trafo 1 Breaker Switch Position"

# Timeseries Questions

## Prototypical Question

Q3.3 from [Demo3](Demo3)
> As a Power System Engineer I would like to request the analogue and digital measurements that are associated with a specific component (identified by its name or unique ID and preferably also a filter on associated properties) so that I later can request the datapoints of the associated timeseries.


## Timeseries Exploration Question

- Any timeseries?
- Show Finland timeseries
- List all Cognite timeseries

## BiddingZoneBorder Questions

- Power flow from NO1 to NO3; for 2025, weekly average, min, max
- Power flow from NO3 to NO1; for 2025, weekly average, min, max.
(Note: this requires looking for a boolean flag = `false`)

## Simple Aggregations
- Energy prices in EUR for NO1; for the second half of 2024, monthly average and min/max range
- Monthly energy price for FI for last year in EUR. Show average, variance, std dev.
- How to find variance and standard deviation of a timeseries?

Statistical knowledge needed for the last couple of questions ([Cognite aggregation](https://developer.cognite.com/dev/concepts/aggregation/)):
- `continuousVariance`: variance of the underlying function when assuming linear or step behavior between data points. When to use: Uneven spacing between data points, if interpolation is a good assumption.
- `discreteVariance`: variance of the discrete set of data points, no weighting for density of points in time. When to use: Evenly spaced data points.
- Since the data points are evenly spaced (price for each hour), the LLM should use `discreteVariance`.
  Then it can calculate the standard deviation using a formula: `stdDev=sqrt(var)`

## Compare Two Timeseries
- Compare energy price (EUR) for NO1 and NO3; for Jan 2025. 
  Find the time intervals where one price is over +-3% cheaper or more expensive than the other. 
  Return these intervals and the average prices in each interval.
  This may give some arbitrage opportunities!

This is a computationally "heavy" question since Cognite doesn't have functions to find such "critical intervals".
Also, timeseries are lengthy so we need to pre-aggregate per interval is (e.g. 1 week, 1 day, 1 hour, etc.)

The LLM has to generate code to:
- Retrieve the two series for the given month and aggregate them (say per day):
- For each pair of data points from the two time series (having the same timestamp and currency), calculate the difference as percentage (of which value?)
- Filter pairs with difference >= 3%

Python code to retrieve data points for two time series and a given time range, without aggregation:
```py
client.time_series.data.retrieve_arrays (
  external_id=["Kraftpriser_NO1_13", "Kraftpriser_NO3_13"],
  start = datetime.datetime(2025, 1, 1, tzinfo=ZoneInfo("UTC")),
  end   = datetime.datetime(2025, 1, 31, tzinfo=ZoneInfo("UTC")),
)
```

## Mixed Question (Union)

- Find energy price for zone NO1 for last year (monthly average, EUR) and its EIC code

The first part (price) needs to be answered from RDF+Cognite, the second (EIC) from RDF only.

## Mixed Question (Join)

- Give me the percentage of time for the past month, where the Voltage readings on the line ARENDAL-KRISTIANSAND are above its operational limit

The PSR (line ARENDAL-KRISTIANSAND) and its operational limits are in RDF, and the timeseries in Cognite.
However, we don't have any voltage timeseries (only Price, Flow, Exchange Rate)
