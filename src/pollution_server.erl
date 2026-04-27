-module(pollution_server).

-export([server_loop/1,
  start/0, stop/0,
  add_station/2,
  add_value/4, remove_value/3,
  get_one_value/3,
  get_station_min/2,
  get_station_mean/2, get_daily_mean/2, get_area_mean/3]).

start() ->
  io:format("server started ~n"),
  register(server, spawn(pollution_server, server_loop, [pollution:create_monitor()])),
  ok.

stop() ->
  io:format("server stopped ~n"),
  server ! stop,
  unregister(server),
  ok.

add_station(Name, Coordinates) ->
  server ! {add_station, self(), {Name, Coordinates}},
  receive
    Reply -> Reply
  end.

add_value(Id, Date, Type, Value) ->
  server ! {add_value, self(), {Id, Date, Type, Value}},
  receive
    Reply -> Reply
  end.

remove_value(Id, Date, Type) ->
  server ! {remove_value, self(), {Id, Date, Type}},
  receive
    Reply -> Reply
  end.

get_one_value(Id, Date, Type) ->
  server ! {get_one_value, self(), {Id, Date, Type}},
  receive
    Reply -> Reply
  end.

get_station_min(Id, Type) ->
  server ! {get_station_min, self(), {Id, Type}},
  receive
    Reply -> Reply
  end.


get_station_mean(Id, Type) ->
  server ! {get_station_mean, self(), {Id, Type}},
  receive
    Reply -> Reply
  end.

%%Day = {R,M,D}
get_daily_mean(Type, Day) ->
  server ! {get_daily_mean, {Type, Day}},
  receive
    Reply -> Reply
  end.

get_area_mean(Type, Point, R) ->
  server ! {get_area_mean, self(), {Type, Point, R}},
  receive
    Reply -> Reply
  end.

handle_change_event(Reply, From, Monitor) ->
  case Reply of
    {error, Message} ->
      From ! {error, Message},
      server_loop(Monitor);
    NewMonitor ->
      From ! ok,
      server_loop(NewMonitor)
  end.

handle_get_event(Reply, From, Monitor) ->
  From ! Reply,
  server_loop(Monitor).

server_loop(Monitor) ->
  receive
    {add_station, From, {Name, Coordinates}} ->
      handle_change_event(pollution:add_station(Name, Coordinates, Monitor), From, Monitor);

    {add_value, From, {Id, Date, Type, Value}} ->
      handle_change_event(pollution:add_value(Id, Date, Type, Value, Monitor), From, Monitor);

    {remove_value, From, {Id, Date, Type}} ->
      handle_change_event(pollution:remove_value(Id, Date, Type, Monitor), From, Monitor);

    {get_one_value, From, {Id, Date, Type}} ->
      handle_get_event(pollution:get_one_value(Id, Date, Type, Monitor), From, Monitor);

    {get_station_min, From, {Id, Type}} ->
      handle_get_event(pollution:get_station_min(Id,Type, Monitor), From, Monitor);

    {get_station_mean, From, {Id, Type}} ->
      handle_get_event(pollution:get_station_mean(Id,Type, Monitor), From, Monitor);

    {get_daily_mean, From, {Type, Day}} ->
      handle_get_event(pollution:get_daily_mean(Type, Day, Monitor), From, Monitor);

    {get_area_mean, From, {Type, Point, R}} ->
      handle_get_event(pollution:get_area_mean(Type, Point, R, Monitor), From, Monitor);

    stop ->
      ok;

    _ ->
      server_loop(Monitor)

  after 60000 ->
    ok
  end.
