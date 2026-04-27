-module(pollution_gen_server).
-behaviour(gen_server).

-export([start_link/0, close/0, crash/0]).
-export([init/1, handle_call/3, handle_cast/2, terminate/2]).
-export([add_station/2, 
         add_value/4, remove_value/3,
         get_one_value/3, get_station_min/2, get_station_mean/2, get_daily_mean/2, get_area_mean/3,
         reset/0]).

start_link() -> gen_server:start_link({local,?MODULE},?MODULE,pollution:create_monitor(),[]).
init(InitialMonitor) ->
  Monitor = case file:read_file("monitor.bin") of
              {ok, Bin} -> binary_to_term(Bin);
              _ -> InitialMonitor
            end,
  {ok, Monitor}.

close() -> gen_server:call(?MODULE,terminate).
crash() -> gen_server:cast(?MODULE,crash).

add_station(Name, Coordinates)   -> gen_server:call(?MODULE, {add_station, Name, Coordinates}).
add_value(Id, Date, Type, Value) -> gen_server:call(?MODULE, {add_value, Id, Date, Type, Value}).
remove_value(Id, Date, Type)     -> gen_server:call(?MODULE, {remove_value, Id, Date, Type}).
get_one_value(Id, Date, Type)    -> gen_server:call(?MODULE, {get_one_value, Id, Date, Type}).
get_station_min(Id, Type)        -> gen_server:call(?MODULE, {get_station_min, Id, Type}).
get_station_mean(Id, Type)       -> gen_server:call(?MODULE, {get_station_mean, Id, Type}).
get_daily_mean(Type, Day)        -> gen_server:call(?MODULE, {get_daily_mean, Type, Day}).
get_area_mean(Type, Point, R)    -> gen_server:call(?MODULE, {get_area_mean, Type, Point, R}).
reset()                          -> gen_server:call(?MODULE, reset).

handle_change(Result, Monitor) ->
  case Result of
    {error, Message} -> {reply, {error, Message}, Monitor};
    NewMonitor ->
      file:write_file("monitor.bin", term_to_binary(NewMonitor)),
      {reply, ok, NewMonitor}
  end.

handle_call({add_station, Name, Coordinates}, _From, Monitor) -> handle_change(pollution:add_station(Name, Coordinates, Monitor), Monitor);
handle_call({add_value, Id, Date, Type, Value}, _From, Monitor) -> handle_change(pollution:add_value( Id, Date, Type, Value, Monitor), Monitor);
handle_call({remove_value, Id, Date, Type}, _From, Monitor) -> handle_change( pollution:remove_value(Id, Date, Type, Monitor), Monitor);
handle_call({get_one_value, Id, Date, Type}, _From, Monitor) -> {reply, pollution:get_one_value(Id, Date, Type, Monitor), Monitor};
handle_call({get_station_min, Id, Type}, _From, Monitor) -> {reply, pollution:get_station_min(Id, Type, Monitor), Monitor};
handle_call({get_station_mean, Id, Type}, _From, Monitor) -> {reply, pollution:get_station_mean( Id, Type, Monitor), Monitor};
handle_call({get_daily_mean, Type, Day}, _From, Monitor) -> {reply, pollution:get_daily_mean(Type, Day, Monitor), Monitor};
handle_call({get_area_mean, Type, Point, R}, _From, Monitor) -> {reply, pollution:get_area_mean(Type, Point, R, Monitor), Monitor};
handle_call(reset, _From, Monitor) -> handle_change(pollution:create_monitor(), Monitor);
handle_call(terminate, _From, Monitor) -> {stop, normal, ok, Monitor}.

handle_cast(crash, Monitor) -> no:exist(), {noreply, Monitor}.
terminate(normal, _Monitor) -> ok.
