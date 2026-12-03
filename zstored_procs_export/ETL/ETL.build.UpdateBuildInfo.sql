-- Database: ETL
-- Schema: build
-- Procedure: UpdateBuildInfo


CREATE   PROCEDURE [build].[UpdateBuildInfo] (
		@accounting_period DATE = NULL
	)
AS 

/*****************************************************************************
**		Name:	[build].[UpdateBuildInfo]
**		Desc:	
**		Tables: ETL.[build].[runinfo]
**
**	Date:		    Author:			         Description:
**	----------	------------	    ---------------------------------------
**	2025-04-22  Vl.Savchuk			Initial version 
**
******************************************************************************/


/*
EXEC ETL.[build].[UpdateBuildInfo] '2025-03-01'
EXEC ETL.[build].[UpdateBuildInfo] '2025-04-01'
EXEC ETL.[build].[UpdateBuildInfo] '2025-05-01'
SELECT * FROM ETL.build.runinfo
TRUNCATE TABLE ETL.build.runinfo
*/

IF @accounting_period IS NULL
BEGIN
	SELECT TOP 1 @accounting_period = current_partition_date FROM EDW_PREPROD.dbo.partition_manager
END 

IF NOT EXISTS (SELECT * FROM ETL.build.runinfo WHERE accounting_period = @accounting_period)
BEGIN
	INSERT INTO ETL.build.runinfo (accounting_period) VALUES (@accounting_period)
END

-- Update count only if there is a diffrent day or new period
UPDATE R1
	SET 
		builds_count = ISNULL(R2.builds_count,0) + 1
FROM  ETL.build.runinfo R1
	INNER JOIN ETL.build.runinfo R2 ON R1.accounting_period = R2.accounting_period AND R2.accounting_period = @accounting_period
WHERE  
	( R2.last_build_datetime IS NULL OR CAST(R2.last_build_datetime AS DATE) <> CAST(GETDATE() AS DATE) )

-- Update allways
UPDATE R1
	SET 
		last_build_datetime = GETDATE()
FROM  ETL.build.runinfo R1
	INNER JOIN ETL.build.runinfo R2 ON R1.accounting_period = R2.accounting_period AND R2.accounting_period = @accounting_period
			
-- remove expired data, keep performance stable
DELETE FROM ETL.build.runinfo 
WHERE accounting_period < DATEADD(month, -12, GETDATE())
