
CREATE VIEW lloyds.vw_Check_Lloyds_Claims_Currency
AS

	SELECT id,
		run_id,
		insert_datetime,
		accounting_period_code,
		currency.value('(ccy/text())[1]', 'NVARCHAR(10)') AS ccy,
		currency.value('(mdate/text())[1]', 'NVARCHAR(20)') AS mdate

	FROM  
		  lloyds.LLoyds_EDW_Checks_Data CROSS APPLY
		  data.nodes('/currencies/currency') AS Currencies(currency)
	WHERE process_name = 'lloyds.vw_Check_Lloyds_Claims_Currency'


