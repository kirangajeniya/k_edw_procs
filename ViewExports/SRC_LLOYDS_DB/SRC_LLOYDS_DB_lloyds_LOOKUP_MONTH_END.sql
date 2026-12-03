
CREATE  VIEW [lloyds].[LOOKUP_MONTH_END]
AS
    SELECT  accounting_period_code AS ReportingMonth ,
            accounting_period_close_date AS CloseDate
    FROM    EDW_PREPROD.dbo.accounting_periods

