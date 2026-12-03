 
CREATE VIEW dbo.LOOKUP_MONTH_END
AS
    /**********************************************************************************
	**		Name:	dbo.V_LOOKUP_MONTH_END
	**		Desc:	A view for replace LOOKUP_MONTH_END table 
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		05/16/2016		Sekhar 	initial view
	**		 
	**		
	**********************************************************************************/

			SELECT accounting_period_code  COLLATE Latin1_General_CI_AI AS ReportingMonth,CAST(CONVERT(char(8), accounting_period_close_date, 112) AS datetime)   AS CloseDate
			FROM   EDW_PREPROD.dbo.accounting_periods

 
 

 
