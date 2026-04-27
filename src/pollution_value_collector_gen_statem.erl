-module(pollution_value_collector_gen_statem).
-behaviour(gen_statem).

-export([start_link/0, stop/0, init/1, callback_mode/0, terminate/3]).
-export([set_station/1, add_value/3, store_data/0]).
-export([setting_station/3, adding_values/3]).

start_link() ->
  gen_statem:start_link({local, ?MODULE}, ?MODULE, [], []).

init([]) -> {ok, setting_station, []}.

set_station(Id) -> gen_statem:call(?MODULE, {station_set, Id}).
add_value(Date, Type, Value) -> gen_statem:call(?MODULE, {new_value, Date, Type, Value}).
store_data() -> gen_statem:call(?MODULE, store_data).

setting_station({call, From}, {station_set, Id}, _Data) ->
  {next_state, adding_values, {Id, []}, [{reply, From, ok}]};
setting_station({call, From}, _Event, _Data) ->
  {keep_state_and_data, [{reply, From, {error, invalid_in_this_state}}]}.

adding_values({call, From}, {new_value, Date, Type, Value}, {Id, Readings}) ->
  {next_state, adding_values, {Id, [{Date, Type, Value} | Readings]}, [{reply, From, ok}]};
adding_values({call, From}, store_data, {Id, Readings}) ->
  Results = lists:map(
    fun({Date, Type, Value}) ->
      pollution_gen_server:add_value(Id, Date, Type, Value)
    end, Readings),
  case lists:keyfind(error, 1, Results) of
    {error, Message} ->
      {next_state, setting_station, [], [{reply, From, {error, Message}}]};
    false ->
      {next_state, setting_station, [], [{reply, From, ok}]}
  end;
adding_values({call, From}, _Event, _Data) ->
  {keep_state_and_data, [{reply, From, {error, invalid_in_this_state}}]}.

stop() -> gen_statem:stop(?MODULE).
terminate(_Reason, _StateName, _StateData) -> ok.

callback_mode()->state_functions.
