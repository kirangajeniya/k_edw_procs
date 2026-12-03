-- Database: Sandbox
-- Schema: dbo
-- Procedure: audit_cash_report

CREATE PROCEDURE [dbo].[audit_cash_report]
	
AS
BEGIN
	 DECLARE @tab table 
 (
    Source_key INT,
 measure_name NVARCHAR(100),
   edw_value MONEY,
  src_value MONEY,
  rundate DATETIME)

	SET NOCOUNT ON;

	IF OBJECT_ID('tempdb..#MeasureResults') IS NOT NULL
    DROP TABLE #MeasureResults;


	 CREATE TABLE #MeasureResults
        (
          Source_key INT NOT NULL ,
          measure_name NVARCHAR(100) NOT NULL ,
          edw_value MONEY NULL ,
          src_value MONEY NULL 
        );
  

INSERT INTO #MeasureResults
SELECT rsda.source_key, 'SG Cash Closed AMount',SUM(rsda.CLSD_AMT_ORIG)CLSD_AMT_ORIG,0.0 
FROM EDW_PREPROD.WHSUSR.rs_direct_account rsda
WHERE rsda.source_key  = 5
AND ACCOUNTING_PERIOD_DATE   = (SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
AND ISNULL(is_procede,0) = 0
GROUP BY rsda.source_key

UNION 
SELECT rsda.source_key, 'LB Cash Closed AMount',ISNULL(SUM(rsda.CLSD_AMT_ORIG),0.0)CLSD_AMT_ORIG ,0.0
FROM EDW_PREPROD.WHSUSR.rs_direct_account rsda
WHERE rsda.source_key = 6
AND ACCOUNTING_PERIOD_DATE   = (SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
AND ISNULL(is_procede,0) = 0
GROUP BY rsda.source_key
UNION 
SELECT rsda.source_key,'HK Cash Closed AMount', SUM(rsda.CLSD_AMT_ORIG)CLSD_AMT_ORIG ,0.0
FROM EDW_PREPROD.WHSUSR.rs_direct_account rsda
WHERE rsda.source_key = 7
AND ACCOUNTING_PERIOD_DATE   = (SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
AND ISNULL(is_procede,0) = 0
GROUP BY rsda.source_key

UPDATE mr 
SET mr.src_value = (SELECT SUM(CAST(ta.ClosedAmountOrig AS DECIMAL(20,2))) FROM EDW_Staging.premium_sg.tds_account AS ta)
FROM #MeasureResults mr
WHERE mr.Source_key = 5
AND measure_name = 'SG Cash Closed AMount';

UPDATE mr 
SET mr.src_value = (SELECT SUM(CAST(ta.ClosedAmountOrig AS DECIMAL(20,2))) FROM EDW_Staging.premium_lb.tds_account AS ta)
FROM #MeasureResults mr
WHERE mr.Source_key = 6
AND measure_name = 'LB Cash Closed AMount';

UPDATE mr 
SET mr.src_value =(SELECT SUM(CAST(ta.ClosedAmountOrig AS DECIMAL(20,2))) FROM EDW_Staging.premium_hk.tds_account AS ta)
FROM #MeasureResults mr
WHERE mr.Source_key = 7
AND measure_name = 'HK Cash Closed AMount';





 ---row counts

 
INSERT INTO #MeasureResults
SELECT rsda.source_key, 'SG Cash rows',COUNT(1),0.0
FROM EDW_PREPROD.WHSUSR.rs_direct_account rsda
WHERE rsda.source_key  = 5
AND ACCOUNTING_PERIOD_DATE   = (SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
AND ISNULL(is_procede,0) = 0
GROUP BY rsda.source_key

UNION 
SELECT rsda.source_key, 'LB Cash rows',COUNT(1),0.0
FROM EDW_PREPROD.WHSUSR.rs_direct_account rsda
WHERE rsda.source_key = 6
AND ACCOUNTING_PERIOD_DATE   = (SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
AND ISNULL(is_procede,0) = 0
GROUP BY rsda.source_key
UNION 
SELECT rsda.source_key,'HK Cash rows', COUNT(1),0.0
FROM EDW_PREPROD.WHSUSR.rs_direct_account rsda
WHERE rsda.source_key = 7
AND ACCOUNTING_PERIOD_DATE   = (SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
AND ISNULL(is_procede,0) = 0
GROUP BY rsda.source_key

UPDATE mr 
SET mr.src_value = (SELECT COUNT(1) FROM EDW_Staging.premium_sg.tds_account AS ta)
FROM #MeasureResults mr
WHERE mr.Source_key = 5
AND measure_name = 'SG Cash rows';

UPDATE mr 
SET mr.src_value = (SELECT COUNT(1) FROM EDW_Staging.premium_lb.tds_account AS ta)
FROM #MeasureResults mr
WHERE mr.Source_key = 6
AND measure_name = 'LB Cash rows';;

UPDATE mr 
SET mr.src_value =(SELECT COUNT(1) FROM EDW_Staging.premium_hk.tds_account AS ta)
FROM #MeasureResults mr
WHERE mr.Source_key = 7
AND measure_name = 'HK Cash rows';;



   insert @tab 
   SELECT mr.Source_key,
          mr.measure_name,
          mr.edw_value,
          mr.src_value,GETDATE() FROM #MeasureResults AS mr;
      
    RETURN select * from @tab
	
  END