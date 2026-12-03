-- Database: ETL
-- Schema: lloyds
-- Procedure: usp_Check_Lloyds_Claims_Currency


CREATE PROCEDURE lloyds.usp_Check_Lloyds_Claims_Currency
	@accounting_period_offset INT = 0,
	@run_id BIGINT = NULL
AS
BEGIN
	
	SET NOCOUNT ON;
	DECLARE @ap_start_current DATETIME 
	DECLARE @ap_start_next DATETIME 
	DECLARE @ap_code_current NVARCHAR(7)
	DECLARE @ap_code_next NVARCHAR(7)
	DECLARE @ap_numeric_current INT
	DECLARE @ap_numeric_next INT
	DECLARE @process_name NVARCHAR(255)
	DECLARE @data XML
	DECLARE @count INT
	DECLARE @sum NUMERIC(38,18)

	SELECT @ap_start_current = ap1.accounting_period_start_date
		, @ap_code_current = ap1.accounting_period_code
		, @ap_numeric_current = REPLACE(ap1.accounting_period_code, '/', '')
		, @ap_start_next = ap2.accounting_period_start_date
		, @ap_code_next = ap2.accounting_period_code
		, @ap_numeric_next = REPLACE(ap2.accounting_period_code, '/', '')
	FROM Insight.dbo.accounting_periods ap1
	CROSS JOIN Insight.dbo.accounting_periods ap2
	CROSS JOIN Insight.dbo.accounting_periods ap3
	WHERE ap3.is_current_openbox_period = 1
	AND ap1.accounting_period_key = ap3.accounting_period_key + @accounting_period_offset
	AND ap2.accounting_period_key = ap1.accounting_period_key + 1

	SET @process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID)

	--this sql checks to see if ccys exist in the fx table for the reporting month.
	;with currentccys as
	(select tirs_currency_code COLLATE SQL_Latin1_General_CP1_CI_AI as tirs_currency_code,
	 K1PERIOD_OF_TIME fdate from EDW_PREPROD.dbo.EDW_TIRS_ROE 
	),

	usedroes as
	(
	select distinct TIRSROECurrCodeSett COLLATE SQL_Latin1_General_CP1_CI_AI as ccy,
	 DATEADD( DAY, -DAY( cast(convert(char(11), claimmovementdate, 113) as datetime)
	 ) + 1, cast(convert(char(11), claimmovementdate, 113) as datetime)
	 )  mdate  from EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS_REPORT
	union
	select distinct TIRSROECurrCodeOrig COLLATE SQL_Latin1_General_CP1_CI_AI as ccy,
	 DATEADD( DAY, -DAY( cast(convert(char(11), claimmovementdate, 113) as datetime)
	 ) + 1, cast(convert(char(11), claimmovementdate, 113) as datetime)
	 )  mdate from EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS_REPORT
	)

	SELECT @data = (SELECT 
		usedroes.ccy,
		usedroes.mdate
		from usedroes left outer join currentccys
		on usedroes.ccy=currentccys.tirs_currency_code and currentccys.fdate=usedroes.mdate
		where
		currentccys.tirs_currency_code is null and usedroes.ccy <> 'NA'
		and fdate >='01-jan-2011'
		FOR XML PATH('currency'), ROOT ('currencies')
	)

	SELECT @count = xml.value('count(/currencies/currency)', 'numeric') 
	FROM  (SELECT @data AS XML) AS a
		
	INSERT INTO lloyds.LLoyds_EDW_Checks_Data
		(run_id, process_name, accounting_period_code, data)
	SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, @data AS data

	INSERT INTO lloyds.LLoyds_EDW_Checks_Summary
		(run_id, process_name, accounting_period_code, count_policy, diff_amount, diff_desc)
	SELECT @run_id AS run_id
		, @process_name AS process_name
		, @ap_code_current AS accounting_period_code
		, COALESCE(@count, 0) AS count_policy
		, COALESCE(@sum, 0) AS diff_amount
		, 'Checks to ensure that required currencies are present in Reg EDW (EDW TIRS ROE) to allow Claims Reserve FX revaluations' AS diff_desc


END
