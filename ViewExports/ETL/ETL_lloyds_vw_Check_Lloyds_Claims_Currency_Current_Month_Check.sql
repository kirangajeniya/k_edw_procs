
CREATE VIEW lloyds.vw_Check_Lloyds_Claims_Currency_Current_Month_Check
AS

	SELECT id,
		run_id,
		insert_datetime,
		accounting_period_code,
		currency.value('(ccy/text())[1]', 'varchar(50)') as currency
	FROM  
		  lloyds.LLoyds_EDW_Checks_Data CROSS APPLY
		  data.nodes('/currencies/currency') AS Currencies(currency)
	WHERE process_name = 'lloyds.usp_Check_Lloyds_Claims_Currency_Current_Month_Check'


