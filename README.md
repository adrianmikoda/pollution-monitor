# Pollution Monitor - OTP-based pollution tracking server

## Table of Contents
- [Introduction](#introduction)
- [Usage](#usage)
- [About](#about)
- [Features](#features)
  - [pollution\_gen\_server API](#pollution_gen_server-api)
  - [Value Collector State Machine](#value-collector-state-machine)
  - [Persistence](#persistence)
  - [Fault Tolerance](#fault-tolerance)
- [Testing](#testing)
- [License](#license)

## Introduction
An Erlang OTP application for managing air pollution monitoring data, built on `gen_server` and `gen_statem` behaviours.


## Usage
1. Make sure Erlang/OTP 25+ is installed.
2. Compile and start the application from your project root:
```sh
rebar3 shell
```

## About
Pollution Monitor is an OTP-based server application that tracks air quality readings across a network of monitoring stations. It allows users to register stations, record pollutant measurements, and query statistics — with state automatically persisted to disk across restarts.

**Key Features:**
- Concurrent-safe access: All monitor operations go through a `gen_server`, serialising state access across concurrent clients.
- Batch value collection: A `gen_statem` collector buffers readings for a station before committing them in a single atomic flush.
- Automatic persistence: State is written to `monitor.bin` on every successful mutation and restored on startup.
- Query API: Query minimum values, means per station, daily means across all stations, and geographic area means.
- Fault-tolerance testing: A `crash/0` function deliberately crashes the server for supervisor testing.

## Features

### `pollution_gen_server` API

A `gen_server` wrapping the core `pollution` module. All operations on the monitor go through synchronous `call`s.

| Function | Description |
|---|---|
| `start_link/0` | Starts the server, restoring state from `monitor.bin` if available |
| `close/0` | Gracefully stops the server |
| `crash/0` | Forces a crash via a non-existent function call — for supervisor testing |
| `add_station(Name, Coords)` | Registers a new monitoring station |
| `add_value(Id, Date, Type, Value)` | Adds a pollution reading to a station |
| `remove_value(Id, Date, Type)` | Removes a specific reading |
| `get_one_value(Id, Date, Type)` | Retrieves a single reading |
| `get_station_min(Id, Type)` | Returns the minimum recorded value for a pollutant type at a station |
| `get_station_mean(Id, Type)` | Returns the mean value for a pollutant type at a station |
| `get_daily_mean(Type, Day)` | Returns the mean across all stations for a given day |
| `get_area_mean(Type, Point, R)` | Returns the mean for stations within a geographic radius |
| `reset/0` | Resets the monitor to an empty state (change is persisted to disk) |

### Value Collector State Machine

`pollution_value_collector_gen_statem` is a `gen_statem` (state-functions mode) that enforces a structured workflow: select a station first, then buffer readings, then commit them all at once.

```
setting_station  ──set_station(Id)──►  adding_values
      ▲                                      │
      └──────── store_data / error ──────────┘
```

| State | Accepted calls |
|---|---|
| `setting_station` | `set_station(Id)` |
| `adding_values` | `add_value(Date, Type, Value)`, `store_data()` |

Calling any function in the wrong state returns `{error, invalid_in_this_state}`.

**Example workflow:**
```erlang
pollution_value_collector_gen_statem:set_station("Krakow-AGH").
pollution_value_collector_gen_statem:add_value({{2024,4,1},{12,0,0}}, "PM10", 45.2).
pollution_value_collector_gen_statem:add_value({{2024,4,1},{13,0,0}}, "PM10", 50.1).
pollution_value_collector_gen_statem:store_data().
```

### Persistence

Every mutating call serialises the updated monitor with `term_to_binary/1` and writes it to `monitor.bin` in the working directory. On startup, `init/1` attempts to read and deserialise this file, falling back to a fresh monitor if it does not exist.

> [!IMPORTANT]
> The `monitor.bin` file is written to the directory from which the Erlang node is started. Make sure the process has write permissions in that directory.

### Fault Tolerance

The `crash/0` function triggers a deliberate server crash by calling `no:exist()`. This is intended for use with an OTP supervisor to verify that the server restarts correctly and that state is restored from `monitor.bin`.

## Testing

Run the full EUnit test suite:

```sh
rebar3 eunit
```
or
```sh
rebar3 eunit --verbose
```
> [!NOTE]
> Test files should be placed in the `test/` directory and named `*_tests.erl`.

## License
This project is licensed under the Apache License 2.0. See the [LICENSE](LICENSE) file for details.
