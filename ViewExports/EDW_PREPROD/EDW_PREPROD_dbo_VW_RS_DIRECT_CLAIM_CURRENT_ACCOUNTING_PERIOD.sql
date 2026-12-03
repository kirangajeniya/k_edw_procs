


CREATE   VIEW [dbo].[VW_RS_DIRECT_CLAIM_CURRENT_ACCOUNTING_PERIOD]
AS

SELECT rsdc.*
FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rsdc
LEFT JOIN (SELECT ap2.accounting_period_date
	FROM [EDW_PREPROD].[dbo].[accounting_periods] ap1
	INNER JOIN [EDW_PREPROD].[dbo].[accounting_periods] ap2 ON ap1.accounting_period_key + 1 = ap2.accounting_period_key
WHERE GETDATE() BETWEEN ap1.accounting_period_close_date AND ap2.accounting_period_close_date) ap ON ap.accounting_period_date = rsdc.accounting_period_date
WHERE ap.accounting_period_date IS NOT NULL
OR (rsdc.insert_datetime >= CAST(DATEADD(DAY,1,EOMONTH(GETDATE(),-2)) AS datetime2)
AND rsdc.accounting_period_date < CAST(DATEADD(DAY,1,EOMONTH(GETDATE(),-1)) AS datetime2))

