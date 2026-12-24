IfError(
    "BC state total   " & If(IsBlank(dfHeader.stateMilesTotal), "—", Text(dfHeader.stateMilesTotal)) &
    "     /     Delivery   " & dfTrip.Text &
    If(dfCanEdit, Char(10) & "Entered by state   " & Text(Sum(colDfStateRows As r, Coalesce(Value(r.miles, "en-US"), 0))), ""),
    "Check miles entered."
)
