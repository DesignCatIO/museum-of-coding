module Model

open Engine

type Status =
    | Empty
    | Preview of Calculation
    | Problem of string
    | Confirmed of Calculation

type State =
    { Expression: string
      Answer: float option
      Angle: Angle
      Status: Status }

type Message =
    | Edit of string
    | Insert of text:string * startIndex:int * endIndex:int
    | SetMode of Angle
    | Clear
    | Confirm

let initial = { Expression = ""; Answer = None; Angle = DEG; Status = Empty }

let private preview expression state =
    let status =
        if expression = "" then Empty
        else
            match evaluate state.Angle state.Answer expression with
            | Error reason -> Problem reason
            | Ok calc -> Preview calc
    { state with Expression = expression; Status = status }

// Leave the native selection alone for all updates except insertions, clear and confirmation.
let update message state =
    match message with
    | Edit text -> preview text state, None
    | Clear -> preview "" state, Some 0
    | SetMode angle ->
        let changed = { state with Angle = angle }
        match state.Status with
        | Confirmed _ -> changed, None
        | _ -> preview state.Expression changed, None
    | Confirm ->
        match state.Status with
        | Preview calc -> { state with Answer = Some calc.Value; Status = Confirmed calc }, Some state.Expression.Length
        | _ -> state, None
    | Insert (text, a, b) ->
        let source = state.Expression
        let prefix, suffix =
            match state.Status with
            | Confirmed _ when a = source.Length && b = a ->
                let continues = text.Length = 1 && "+-−*×/÷^!".Contains(text)
                (if continues then "Ans" else ""), ""
            | _ -> source[..min a b - 1], source[max a b..]
        let expression = prefix + text + suffix
        preview expression state, Some (prefix.Length + text.Length)
