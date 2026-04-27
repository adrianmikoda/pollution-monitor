-module(pollution).
-export([create_monitor/0,
         add_station/3,
         add_value/5, remove_value/4,
         get_one_value/4, get_station_min/3, get_station_mean/3, get_daily_mean/3, get_area_mean/4]).

-record(monitor, {stations = dict:new()}).
-record(station, {name, coordinates, measurements = dict:new()}).
%%monitor.stations = dict(Name -> station)
%%station.measurements = dict(Date -> dict(Type -> Value))

create_monitor() ->
  #monitor{}.

date_to_string({{Y,M,D},{H,Min,S}}) ->
  lists:flatten(io_lib:format("~4..0B-~2..0B-~2..0B ~2..0B:~2..0B:~2..0B", [Y,M,D,H,Min,S])).

day_to_string({Y, M, D}) ->
  lists:flatten(io_lib:format("~4..0B-~2..0B-~2..0B", [Y, M, D])).

update_station(Name, Station, Stations, Monitor) ->
  NewStations = dict:store(Name, Station, Stations),
  Monitor#monitor{stations = NewStations}.

add_station(Name, Coordinates, Monitor) when is_list(Name), is_tuple(Coordinates) ->
  Stations = Monitor#monitor.stations,
  case dict:find(Name, Stations) of
    error ->
      StationsList = dict:to_list(Monitor#monitor.stations),
      FoundStations = [S || {_, S} <- StationsList, S#station.coordinates == Coordinates],
      case FoundStations of
        [_|_] ->
          ErrorMessage = lists:flatten(io_lib:format("station at ~w already exists", [Coordinates])),
          {error, ErrorMessage};
        [] ->
          Station = #station{name = Name, coordinates = Coordinates},
          NewStations = dict:store(Name, Station, Stations),
          NewMonitor = Monitor#monitor{stations = NewStations},
          NewMonitor
      end;
    {ok, _} ->
      ErrorMessage = lists:flatten(io_lib:format("station ~s already exists", [Name])),
      {error, ErrorMessage}
  end.

add_reading(Name, Date, Type, Value, Station, Stations, Monitor) ->
  Measurements = Station#station.measurements,
  case dict:find(Date, Measurements) of
    error ->
      Readings = dict:new(),
      NewReadings = dict:store(Type, Value, Readings),
      NewMeasurements = dict:store(Date, NewReadings, Measurements),
      update_station(Name, Station#station{measurements = NewMeasurements}, Stations, Monitor);
    {ok, Readings} ->
      case dict:find(Type, Readings) of
        error ->
          NewReadings = dict:store(Type, Value, Readings),
          NewMeasurements = dict:store(Date, NewReadings, Measurements),
          update_station(Name, Station#station{measurements = NewMeasurements}, Stations, Monitor);
        {ok, _} ->
          ErrorMessage = lists:flatten(io_lib:format("reading for ~s already exists at station ~s on ~s", [Type, Name, date_to_string(Date)])),
          {error, ErrorMessage}
      end
  end.

remove_reading(Name, Date, Type, Station, Stations, Monitor) ->
  Measurements = Station#station.measurements,
  case dict:find(Date, Measurements) of
    error ->
      ErrorMessage = lists:flatten(io_lib:format("no measurements for station ~s on ~s exist", [Name, date_to_string(Date)])),
      {error, ErrorMessage};
    {ok, Readings} ->
      case dict:find(Type, Readings) of
        error ->
          ErrorMessage = lists:flatten(io_lib:format("no ~s reading for station ~s on ~s exist", [Type, Name, date_to_string(Date)])),
          {error, ErrorMessage};
        {ok, _} ->
          NewReadings = dict:erase(Type, Readings),
          NewMeasurements = dict:store(Date, NewReadings, Measurements),
          update_station(Name, Station#station{measurements = NewMeasurements}, Stations, Monitor)
      end
  end.

get_reading(Date, Type, Station) ->
  Measurements = Station#station.measurements,
  Name = Station#station.name,
  case dict:find(Date, Measurements) of
    error ->
      ErrorMessage = lists:flatten(io_lib:format("no measurements for station ~s on ~s exist", [Name, date_to_string(Date)])),
      {error, ErrorMessage};
    {ok, Readings} ->
      case dict:find(Type, Readings) of
        error ->
          ErrorMessage = lists:flatten(io_lib:format("no ~s reading for station ~s on ~s exist", [Type, Name, date_to_string(Date)])),
          {error, ErrorMessage};
        {ok, V} ->
          V
      end
  end.

get_min_reading(Type, Station) ->
  MeasurementsDict = Station#station.measurements,
  Function = fun({_, ReadingsDict}, Acc) ->
    case dict:find(Type, ReadingsDict) of
      error -> Acc;
      {ok, V} -> [V | Acc]
    end
             end,
  Values = lists:foldl(Function, [], dict:to_list(MeasurementsDict)),
  case Values of
    [] ->
      Name = Station#station.name,
      ErrorMessage = lists:flatten(io_lib:format("no readings of type ~s in station ~s", [Type, Name])),
      {error, ErrorMessage};
    _ -> lists:min(Values)
  end.

get_station(Id, Monitor) ->
  Stations = Monitor#monitor.stations,
  case Id of
    Name when is_list(Name) ->
      case dict:find(Name, Stations) of
        error ->
          ErrorMessage = lists:flatten(io_lib:format("station ~s does not exist", [Name])),
          {error, ErrorMessage};
        {ok, Station} ->
          Station
      end;
    Coordinates when is_tuple(Coordinates) ->
      StationsList = dict:to_list(Monitor#monitor.stations),
      FoundStations = [S || {_, S} <- StationsList, S#station.coordinates == Coordinates],
      case FoundStations of
        [] ->
          ErrorMessage = lists:flatten(io_lib:format("station at ~w does not exist", [Coordinates])),
          {error, ErrorMessage};
        [Station|_] ->
          Station
      end
  end.

add_value(Id, Date, Type, Value, Monitor) ->
  Stations = Monitor#monitor.stations,
  Station = get_station(Id, Monitor),
  case Station of
    {error, ErrorMessage} -> {error, ErrorMessage};
    Station ->
      Name = Station#station.name,
      add_reading(Name, Date, Type, Value, Station, Stations, Monitor)
  end.

remove_value(Id, Date, Type, Monitor) ->
  Stations = Monitor#monitor.stations,
  Station = get_station(Id, Monitor),
  case Station of
    {error, ErrorMessage} -> {error, ErrorMessage};
    Station ->
      Name = Station#station.name,
      remove_reading(Name, Date, Type, Station, Stations, Monitor)
  end.

get_one_value(Id, Date, Type, Monitor) ->
  Station = get_station(Id, Monitor),
  case Station of
    {error, ErrorMessage} -> {error, ErrorMessage};
    Station ->
      get_reading(Date, Type, Station)
  end.

get_station_min(Id, Type, Monitor) ->
  Station = get_station(Id, Monitor),
  case Station of
    {error, ErrorMessage} -> {error, ErrorMessage};
    Station ->
      get_min_reading(Type, Station)
  end.

get_station_mean(Id, Type, Monitor) ->
  Station = get_station(Id, Monitor),
  case Station of
    {error, ErrorMessage} -> {error, ErrorMessage};
    Station ->
      Function = fun({_, Readings}, {S, C}) ->
        case dict:find(Type, Readings) of
          error ->
            {S, C};
          {ok, V} ->
            {S + V, C + 1}
        end
                 end,
      case lists:foldl(Function, {0, 0}, dict:to_list(Station#station.measurements)) of
        {_, 0} ->
          ErrorMessage = lists:flatten(io_lib:format("no readings of type ~s in station ~s", [Type, Station#station.name])),
          {error, ErrorMessage};
        {Sum, Count} ->
          Sum/Count
      end
  end.

%%Day = {R,M,D}
get_daily_mean(Type, Day, Monitor) ->
  Function = fun({_, Station}, {Sum, Count}) ->
    Measurements = Station#station.measurements,
    lists:foldl(
      fun({{D, _}, Readings}, {S, C}) ->
        case D of
          Day ->
            case dict:find(Type, Readings) of
              error -> {S, C};
              {ok, V} -> {S + V, C + 1}
            end;
          _ ->
            {S, C}
        end
      end,
      {Sum, Count},
      dict:to_list(Measurements))
             end,
  case lists:foldl(Function, {0, 0}, dict:to_list(Monitor#monitor.stations)) of
    {_, 0} ->
      ErrorMessage = lists:flatten(io_lib:format("no readings of type ~s on ~s", [Type, day_to_string(Day)])),
      {error, ErrorMessage};
    {Sum, Count} ->
      Sum/Count
  end.

coordinates_inside_circle(Point, R, {X, Y}) ->
  {PX, PY} = Point,
  DX = X - PX,
  DY = Y - PY,
  DX*DX + DY*DY =< R*R.

get_area_mean(Type, Point, R, Monitor) ->
  StationsList = dict:to_list(Monitor#monitor.stations),
  Function = fun({_, Station}, {Sum, Count}) ->
    case coordinates_inside_circle(Point, R, Station#station.coordinates) of
      false ->
        {Sum, Count};
      true ->
        Measurements = Station#station.measurements,
        {S, C} = lists:foldl(fun({_, Readings}, {S, C}) -> case dict:find(Type, Readings) of error -> {S, C}; {ok, V} -> {S + V, C + 1} end end,
          {0, 0},
          dict:to_list(Measurements)),
        {Sum + S, Count + C}
    end
             end,
  case lists:foldl(Function, {0, 0}, StationsList) of
    {_, 0} ->
      ErrorMessage = lists:flatten(io_lib:format("no readings of type ~s in given area", [Type])),
      {error, ErrorMessage};
    {Sum, Count} ->
      Sum/Count
  end.
