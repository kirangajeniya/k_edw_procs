

CREATE   VIEW [dbo].[VW_RS_DIRECT_UNDERWRITING_CURRENT_ACCOUNTING_PERIOD]
AS

SELECT rsdu.*
FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rsdu
LEFT JOIN (SELECT ap2.accounting_period_date
	FROM [EDW_PREPROD].[dbo].[accounting_periods] ap1
	INNER JOIN [EDW_PREPROD].[dbo].[accounting_periods] ap2 ON ap1.accounting_period_key + 1 = ap2.accounting_period_key
WHERE GETDATE() BETWEEN ap1.accounting_period_close_date AND ap2.accounting_period_close_date) ap ON ap.accounting_period_date = rsdu.accounting_period_date
WHERE ap.accounting_period_date IS NOT NULL
OR (rsdu.insert_datetime >= CAST(DATEADD(DAY,1,EOMONTH(GETDATE(),-2)) AS datetime2)
AND rsdu.accounting_period_date < CAST(DATEADD(DAY,1,EOMONTH(GETDATE(),-1)) AS datetime2))



