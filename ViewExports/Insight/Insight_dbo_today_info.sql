
CREATE VIEW dbo.today_info
AS
    /**********************************************************************************
	**		Name:	dbo.today_info
	**		Desc:	A view to be used by cognos for reporting purposes
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		08/13/2012		Neil Reilly		Displays accounting period info and etl.dbo.day info for today's date
	**
	**		
	**********************************************************************************/

WITH    ap
          AS ( SELECT   accounting_period_key ,
                        accounting_period_code ,
                        accounting_period_date
               FROM     INSIGHT..accounting_periods
             )
    SELECT  day_key ,
            sql_date ,
            openbox_accounting_period_key ,
            o_ap.accounting_period_code AS openbox_accounting_period_code,
            o_ap.accounting_period_date AS openbox_accounting_period_date,
            genius_accounting_period_key ,
            g_ap.accounting_period_code AS genius_accounting_period_code,
            g_ap.accounting_period_date AS genius_accounting_period_date,
            darwin_accounting_period_key ,
            d_ap.accounting_period_code AS darwin_accounting_period_code,
            d_ap.accounting_period_date AS darwin_accounting_period_date,
            tirs_accounting_period_key ,
            t_ap.accounting_period_code AS tirs_accounting_period_code ,
            t_ap.accounting_period_date AS tirs_accounting_period_date
    FROM    etl.dbo.day d (NOLOCK)
            LEFT JOIN ap o_ap (NOLOCK) ON openbox_accounting_period_key = o_ap.accounting_period_key
            LEFT JOIN ap g_ap (NOLOCK) ON genius_accounting_period_key = g_ap.accounting_period_key
            LEFT JOIN ap d_ap (NOLOCK) ON darwin_accounting_period_key = d_ap.accounting_period_key
            LEFT JOIN ap t_ap (NOLOCK) ON tirs_accounting_period_key = t_ap.accounting_period_key
    WHERE   yesterday = 1

