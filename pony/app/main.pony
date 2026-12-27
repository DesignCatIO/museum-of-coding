use "actor_pinning"
use "time"

class Poll is TimerNotify
  let _owner: Main

  new iso create(owner: Main) => _owner = owner

  fun ref apply(timer: Timer, count: U64): Bool =>
    _owner.tick()
    true

actor Main
  let _env: Env
  let _auth: PinUnpinActorAuth
  let _timers: Timers = Timers
  let _screen: Screen = Screen
  let _panel: Panel
  let _event: Event = Event
  var _thread: ULong = 0
  var _closed: Bool = false

  fun @runtime_override_defaults(options: RuntimeOptions) =>
    options.ponymaxthreads = 2

  new create(env: Env) =>
    _env = env
    _panel = Panel(_screen)
    _auth = PinUnpinActorAuth(env.root)
    ActorPinning.request_pin(_auth)
    start()

  be start() =>
    if not ActorPinning.is_successfully_pinned(_auth) then start(); return end
    _thread = @SDL_ThreadID()
    try
      _screen.open()?
      _timers(Timer(Poll(this), 1, 12_000_000))
    else
      _stop("SDL initialization failed, " + _screen.diagnostic())
    end

  be tick() =>
    // Only a wake-up crosses actors. The model and view share one owner.
    if _closed then return end
    if (not ActorPinning.is_successfully_pinned(_auth)) or
      (_thread != @SDL_ThreadID())
    then
      _stop("Lost SDL scheduler thread")
      return
    end
    var n: USize = 0
    while (n < 64) and _screen.poll(_event) do
      if not _panel.handle(_event) then _stop(); return end
      n = n + 1
    end
    _panel.draw()
    if _screen.problem != "" then _stop(_screen.problem) end

  fun ref _stop(reason: String = "") =>
    _closed = true
    _timers.dispose()
    if reason != "" then
      _env.err.print(reason)
      _env.exitcode(1)
    end
    _screen.close()
    ActorPinning.request_unpin(_auth)
