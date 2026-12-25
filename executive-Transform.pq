let
    Source = Csv.Document(File.Contents("C:\Portfolio\payments.csv"), [Delimiter=",", Columns=6, Encoding=65001]),
    Headers = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    Clean = Table.TransformColumns(Headers,{{"Channel",Text.Trim},{"Course",Text.Trim},{"Status",Text.Trim}}),
    Typed = Table.TransformColumnTypes(Clean,{{"Attempt",Int64.Type},{"PricePaise",Int64.Type},{"Period",type text},{"Course",type text},{"Channel",type text},{"Status",type text}}),
    Valid = if Table.RowCount(Table.Distinct(Typed,{"Attempt"})) <> Table.RowCount(Typed) or Table.RowCount(Table.SelectRows(Typed, each [PricePaise]<=0 or not List.Contains({"Paid","Refunded","Failed"},[Status])))>0 then error "Invalid attempt, price or status" else Typed
in
    Table.AddColumn(Valid, "MonthStart", each Date.FromText([Period] & "-01", [Format="yyyy-MM-dd", Culture="en-US"]), type date)