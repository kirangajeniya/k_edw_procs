-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_populate_DIRECT_CLAIM_ICP


-- EXEC EDW_PREPROD.[dbo].[usp_populate_DIRECT_CLAIM_ICP]
--25 minute runtime on uat...
--select * FROM etl.dbo.etl_controller where process_name LIKE '%usp_populate_DIRECT_CLAIM_ICP%'

CREATE  PROCEDURE [dbo].[usp_populate_DIRECT_CLAIM_ICP]
AS 

	/*****************************************************************************
	**		Name:	dbo.usp_populate_DIRECT_CLAIM_ICP
	**		Desc:	
	**		Tables:  
	**			EDW_PREPROD.whsusr.RS_DIRECT_CLAIM
	**
	** 			This proc runs as part of the EDW1 build and sets the ICP values
	**
	**	Date:		    Author:			         Description:
	**	----------	------------	       ---------------------------------------
	**	2021-04-15  Robert Mc Gonigle    Initial creation as part of EDW2 Genius integration.
	**	2021-12-14  Tom Pickrell         Change update for Bespoke to use plcy_prod_dept_name instead of prod_dept_name from mpd
	**  2024-10-21  SnGaikwad			       Updated logic to put ICP on Bespoke policies(with MBU 'EUC') that have â€˜Affinityâ€™ and â€˜Programmesâ€™ as â€˜Section Nameâ€™.
	**	2025-04-22  Vl.Savchuk			 DENG-59 Updating of records created by current build only
	******************************************************************************/


SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP


    BEGIN TRY 

        BEGIN TRANSACTION 
			DECLARE @build_start_datetime DATETIME = ETL.build.GetCurrentBuildStartDateTime()
		    DECLARE @accounting_period_for_load DATETIME= ( SELECT TOP 1 current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
			DECLARE @builds_count INT = ETL.build.GetBuildsCountForPeriod(CAST(@accounting_period_for_load AS DATE))

        --START of code migrated from proc EDW_Staging.Dragon.usp_load_TDS_Claims

UPDATE  rsdc
SET     
        --SELECT DISTINCT        rsdc.source_key, MP.PLCY_NBR, 
        TransactionICP = 
          CASE 
		        WHEN INSRD_CD = 'AWAU'
			        THEN CASE 
                WHEN CONVERT(DATETIME, INCEPT__1) < '01/01/2008'
                THEN 0.85
                WHEN CONVERT(DATETIME, INCEPT__1) > '12/31/2007'
                THEN 0.7
                ELSE 0
              END

				  --when CARRIER_ABBREV = 'AWNAC' then
						--case
						--	when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '12/31/2006' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL' then  '0.50' 
						--	when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '01/01/2008'  and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL' then  '0.85' 
						--	when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '12/31/2007'  and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL' then  '0.70' 
						--	else '0'
						--end

			WHEN INSRD_CD IN ('AWNAC', 'NUIC')      
			  THEN CASE WHEN CONVERT(DATETIME, INCEPT__1) >= '12/31/2006'
			              AND RISK_LOC_ST_CD = 'FL'
			         THEN 0.50
				 WHEN CONVERT(DATETIME, INCEPT__1) < '01/01/2008'
				      AND RISK_LOC_ST_CD <> 'FL'
				 THEN 0.85
				 WHEN CONVERT(DATETIME , INCEPT__1) > '12/31/2007'
				      AND RISK_LOC_ST_CD <> 'FL'
			         THEN 0.70
				 ELSE 0
			         END

				  --when CARRIER_ABBREV = 'AWRE' then
						--case
						--	when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '02/29/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL'  then  '0.50' 
						--	when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) > '02/29/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL'  then  '0.70' 
						--	else '0'
						--end
            				 
			  WHEN INSRD_CD in ('AWRE', 'AWIC')
			  THEN CASE WHEN CONVERT(DATETIME , INCEPT__1) > '02/29/2008'
			   AND RISK_LOC_ST_CD = 'FL'
			   THEN 0.50
			   WHEN CONVERT(DATETIME , INCEPT__1) > '02/29/2008'
			    AND RISK_LOC_ST_CD <> 'FL'
			   THEN 0.70
			   ELSE 0
			   END


				  --when CARRIER_ABBREV in ( 'DNA', 'CIC', 'CSIC', 'PRIC', 'GAIC', 'AWSIC') then
						--case
						--	when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) < '10/20/2008' then  '0' 
						--	when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  = 'FL'  then  '0.50' 
						--	when CONVERT(DATETIME,clm.POLICY_EFFECTIVE_DATE) >= '10/20/2008' and case when (clm.INSURANCE_TYPE_DESC = 'Property' or clm.DRAGON_PRODUCT in ('All Risk','DIC','Casualty Automobile') or clm.RESERVEGROUP LIKE '%-CAN') AND clm.ACCIDENT_STATE is not null THEN clm.ACCIDENT_STATE else CLM.INSURED_STATE end  <> 'FL'  then  '0.70' 
						--	else '0'
						--end
            			   
         WHEN INSRD_CD IN ( 'DNA' , 'CIC' , 'CSIC' , 'PRIC' , 'GAIC', 'AWSIC' )
			   THEN CASE WHEN CONVERT(DATETIME , INCEPT__1) < '10/20/2008'
			     THEN '0'
			     WHEN CONVERT(DATETIME , INCEPT__1) >= '10/20/2008'
			      AND RISK_LOC_ST_CD = 'FL'
			     THEN 0.50
			     WHEN CONVERT(DATETIME , INCEPT__1) >= '10/20/2008'
			      AND RISK_LOC_ST_CD <> 'FL'
			     THEN 0.70
			     ELSE 0
			     END
			   
			   WHEN INSRD_CD IN ( 'DSI','AWSLIC' )
			   THEN CASE WHEN CONVERT(DATETIME , INCEPT__1) < '10/20/2008'
			   THEN 0
			   WHEN CONVERT(DATETIME , INCEPT__1) >= '10/20/2008'
			    AND CONVERT(DATETIME , INCEPT__1) < '01/01/2010'
			   THEN 0.63
			   WHEN CONVERT(DATETIME , INCEPT__1) >= '01/01/2010'
			   THEN 0.70
			   ELSE 0
			  END
          
       WHEN INSRD_CD <> 'AWAE' AND rsdc.accounting_period_date >='1/1/2018' THEN 0
			 WHEN INSRD_CD = 'AWAE' THEN 0.85
       END
       , TRANSACTIONICPFLAG = CASE WHEN CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                    THEN 'Gross'
                    ELSE 'Net'
					END COLLATE database_default
--FROM    EDW_PREPROD.whsusr.RS_DIRECT_CLAIM rsdc
--        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW SD 
--			ON rsdc.DIRECT_MSTR_PLCY_OID COLLATE database_default = SD.BE_ID
--        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP 
--			ON MP.PLCY_SECT_DET = SD.BE_ID
--                AND SD.END_DATE = '12/31/9999'
FROM    EDW_PREPROD.whsusr.RS_DIRECT_CLAIM rsdc
        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP 
        ON rsdc.DIRECT_MSTR_PLCY_OID COLLATE database_default = MP.BE_ID
WHERE rsdc.accounting_period_date = @accounting_period_for_load
	AND (rsdc.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rsdc.accounting_period_date, rsdc.insert_datetime, @builds_count) = 1 )
    AND rsdc.source_key = 3 --  Dragon only


        --END of code migrated from proc EDW_Staging.Dragon.usp_load_TDS_Claims
        --START of code migrated from proc EDW_Staging.dbo.usp_CLM_InterTDS_CDC


UPDATE  rsdc
SET     

        --SELECT
        --rsdc.source_key, MP.PLCY_NBR, 
        TransactionICP = CASE WHEN INSRD_CD IN ( 'NUIC', 'AWRE' )
                        AND CAST(INCEPT__1 AS DATETIME) > '12/31/2006'
                        AND RISK_LOC_ST_CD = 'FL' 
                   THEN 0.50
                   WHEN INSRD_CD IN ( 'AWAU', 'NUIC', 'AWACUS', 'AWRE' )
                        AND PLCY_PROD_SECT_CD COLLATE database_default IN (
                        SELECT  SectionCode
                        --FROM   EDW_STAGING.dbo.stg_cbe_productgroup
                        FROM   EDW_STAGING.genius.productgroup
                        WHERE   ( SectionName LIKE '%Lexington%' )
                                OR ( ProductDepartmentName LIKE '%Lexington%' ) )
                        AND ASSMD_DIRECT_CD = 'A'
                        AND ( CAST(INCEPT__1 AS DATETIME) BETWEEN '07/01/2004'
                                                          AND '12/31/2004' )
                   THEN 0
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND LOB_CD IN ( 'C1A', 'ENERGY', 'ENER' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                        AND   '05/31/2006'
                   THEN 14.0000 / 34.0000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND LOB_CD IN ( 'C1A', 'ENERGY', 'ENER' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '06/01/2006'
                                                        AND   '05/31/2007'
                   THEN 21.5000 / 41.5000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND LOB_CD IN ( 'C1A', 'ENERGY', 'ENER' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '06/01/2007'
                                                        AND   '12/31/2007'
                   THEN .80
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                        AND   '09/30/2005'
                   THEN 35.0000 / 55.0000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2005'
                                                        AND   '03/31/2006'
                   THEN 45.0000 / 65.0000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '04/01/2006'
                                                        AND   '10/31/2006'
                   THEN 35.0000 / 55.0000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) < '10/01/2004'
                   THEN 0.8500
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                        AND   '1/1/2008'
                   THEN 25.0000 / 45.0000
                   WHEN INSRD_CD IN ( 'AWAU', 'NUIC', 'AWACUS', 'AWAE', 'AWRE' )
                        AND CAST(INCEPT__1 AS DATETIME) < '1/1/2008' 
                   THEN 0.85
                   WHEN INSRD_CD IN ( 'AWAS','AWLB', 'AWSW','AWLL','AWAL' ) 
                   THEN 0
                   WHEN INSRD_CD IN ( 'AWAE', 'AWAR', 'AWSP' )
                        AND CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                   THEN 0.85
                   WHEN INSRD_CD IN ( 'AWAU', 'NUIC', 'AWACUS', 'AWRE' )
                        AND CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                   THEN 0.70
                   WHEN INSRD_CD = 'AWAC' 
                   THEN 1.0
					END 
       , TRANSACTIONICPFLAG = CASE WHEN CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                    THEN 'Gross'
                    ELSE 'Net'
					END COLLATE database_default
--FROM    EDW_PREPROD.whsusr.RS_DIRECT_CLAIM rsdc
--        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW SD 
--			ON rsdc.DIRECT_MSTR_PLCY_OID COLLATE database_default = SD.BE_ID
--        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP 
--			ON MP.PLCY_SECT_DET = SD.BE_ID
--                AND SD.END_DATE = '12/31/9999'
FROM    EDW_PREPROD.whsusr.RS_DIRECT_CLAIM rsdc
        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP 
        ON rsdc.DIRECT_MSTR_PLCY_OID COLLATE database_default = MP.BE_ID
WHERE rsdc.accounting_period_date = @accounting_period_for_load
	AND (rsdc.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rsdc.accounting_period_date, rsdc.insert_datetime, @builds_count) = 1 )
    AND rsdc.source_key <> 3 -- everything except Dragon

        SET @vn_rows_processed = ROWCOUNT_BIG()

UPDATE  rsdc
SET     TransactionICP = SC.ICPValue
FROM    EDW_PREPROD.whsusr.RS_DIRECT_CLAIM rsdc
			INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP 
        ON rsdc.DIRECT_MSTR_PLCY_OID COLLATE database_default = MP.BE_ID
			INNER JOIN EDW_STAGING.dbo.STG_Policy_ICP_SpecialCases SC 
				ON MP.PLCY_NBR COLLATE database_default = SC.PolicyReferenceID
WHERE rsdc.accounting_period_date = @accounting_period_for_load
	AND (rsdc.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rsdc.accounting_period_date, rsdc.insert_datetime, @builds_count) = 1 )
	
UPDATE  rsdc
SET     TransactionICP = 1
FROM    EDW_PREPROD.whsusr.RS_DIRECT_CLAIM rsdc
			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW SD 
			ON rsdc.DIRECT_MSTR_PLCY_OID COLLATE database_default = SD.BE_ID
			                AND SD.END_DATE = '12/31/9999'
			INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP 
				ON MP.PLCY_SECT_DET = SD.BE_ID
                    AND SD.END_DATE = '12/31/9999'
WHERE   rsdc.accounting_period_date = @accounting_period_for_load
	AND (rsdc.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rsdc.accounting_period_date, rsdc.insert_datetime, @builds_count) = 1 )
	AND MP.INSRD_CD = 'AWAC'

    DROP TABLE IF EXISTS #MAP_POLICY_DIRECT;

CREATE TABLE #MAP_POLICY_DIRECT (
  [DIRECT_MSTR_PLCY_OID] [varchar](30) COLLATE Latin1_General_CI_AI NULL,
	[ASSMD_DIRECT_CD] [varchar](30)COLLATE SQL_Latin1_General_CP1_CI_AS,
	[RISK_LOC_ST_CD] [varchar](30) COLLATE SQL_Latin1_General_CP1_CI_AS,	
	[LOB_CD] [varchar](30) COLLATE SQL_Latin1_General_CP1_CI_AS,	
	[INSRD_CD] [varchar](30) COLLATE SQL_Latin1_General_CP1_CI_AS,	
	[INCEPT__1] [datetime] ,	
	[PLCY_SECT_CD] [varchar](30) COLLATE SQL_Latin1_General_CP1_CI_AS,	
	[PLCY_PROD_SECT_CD] [varchar](30)COLLATE SQL_Latin1_General_CP1_CI_AS,
	[MAPPOL_PK_ID] [int] IDENTITY (1,1) Primary Key)
	
	Insert into #MAP_POLICY_DIRECT ([DIRECT_MSTR_PLCY_OID], [ASSMD_DIRECT_CD],[RISK_LOC_ST_CD],[LOB_CD],[INSRD_CD],[INCEPT__1],[PLCY_SECT_CD],[PLCY_PROD_SECT_CD])
	Select distinct
  	[DIRECT_MSTR_PLCY_OID]
    , [ASSMD_DIRECT_CD] 
			,[RISK_LOC_ST_CD] 	
			,[LOB_CD] 	
			,[INSRD_CD] 	
			,[INCEPT__1]	
			,[PLCY_SECT_CD]
			,[PLCY_PROD_SECT_CD]
FROM    EDW_PREPROD.whsusr.RS_DIRECT_CLAIM rsdc
        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP 
        ON rsdc.DIRECT_MSTR_PLCY_OID COLLATE database_default = MP.BE_ID
WHERE   rsdc.accounting_period_date = @accounting_period_for_load --'2021-04-01 00:00:00.000'
	AND (rsdc.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rsdc.accounting_period_date, rsdc.insert_datetime, @builds_count) = 1 )
	AND TRANSACTIONICPFLAG IN ('Uncoded', '-9999')

--SELECT * FROM #MAP_POLICY_DIRECT

UPDATE  rsdc
SET     TransactionICP = CASE WHEN INSRD_CD = 'NUIC'
                        AND CAST(INCEPT__1 AS DATETIME) > '12/31/2006'
                        AND RISK_LOC_ST_CD = 'FL' 
                   THEN 0.50
                   WHEN INSRD_CD IN ( 'AWAU', 'NUIC', 'AWACUS' )
                        AND PLCY_PROD_SECT_CD  IN (
                        SELECT  SectionCode
                        --FROM   EDW_STAGING.dbo.stg_cbe_productgroup
                        FROM   EDW_STAGING.genius.productgroup
                        WHERE   ( SectionName LIKE '%Lexington%' )
                                OR ( ProductDepartmentName LIKE '%Lexington%' ) )
                        AND ASSMD_DIRECT_CD = 'A'
                        AND ( CAST(INCEPT__1 AS DATETIME) BETWEEN '07/01/2004'
                                                          AND '12/31/2004' )
                   THEN 0
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND LOB_CD IN ( 'C1A', 'ENERGY', 'ENER' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                        AND   '05/31/2006'
                   THEN 14.0000 / 34.0000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND LOB_CD IN ( 'C1A', 'ENERGY', 'ENER' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '06/01/2006'
                                                        AND   '05/31/2007'
                   THEN 21.5000 / 41.5000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND LOB_CD IN ( 'C1A', 'ENERGY', 'ENER' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '06/01/2007'
                                                        AND   '12/31/2007'
                   THEN .80
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                        AND   '09/30/2005'
                   THEN 35.0000 / 55.0000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2005'
                                                        AND   '03/31/2006'
                   THEN 45.0000 / 65.0000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '04/01/2006'
                                                        AND   '10/31/2006'
                   THEN 35.0000 / 55.0000
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) < '10/01/2004'
                   THEN 0.8500
                   WHEN INSRD_CD IN ( 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                        AND   '1/1/2008'
                   THEN 25.0000 / 45.0000
                   WHEN INSRD_CD IN ( 'AWAU', 'NUIC', 'AWACUS', 'AWAE' )
                        AND CAST(INCEPT__1 AS DATETIME) < '1/1/2008' 
                   THEN 0.85
                   WHEN INSRD_CD IN ( 'AWAE', 'AWAR' )
                        AND CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                   THEN 0.85
                   WHEN INSRD_CD IN ( 'AWAU', 'NUIC', 'AWACUS' )
                        AND CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                   THEN 0.70
                   WHEN INSRD_CD = 'AWAC' THEN 1.0
                   WHEN INSRD_CD IN ( 'AWLB', 'AWSW','AWLL','AWAL') THEN 0
					END 
   ,TRANSACTIONICPFLAG = CASE WHEN CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                   THEN 'Gross'
                   ELSE 'Net'
					END 
FROM    EDW_PREPROD.whsusr.RS_DIRECT_CLAIM rsdc
        LEFT OUTER JOIN #MAP_POLICY_DIRECT MP 
			ON rsdc.[DIRECT_MSTR_PLCY_OID]  = MP.DIRECT_MSTR_PLCY_OID
WHERE   rsdc.accounting_period_date = @accounting_period_for_load --'2021-04-01 00:00:00.000'
	AND (rsdc.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rsdc.accounting_period_date, rsdc.insert_datetime, @builds_count) = 1 )
	AND TRANSACTIONICPFLAG IN ('Uncoded', '-9999')
  
    --END of code migrated from proc [EDW_Staging].dbo.[usp_CLM_InterTDS_CDC]


    --START of code migrated from proc EDW_Staging.SSIS.usp_STG_Transaction_Icp_Common

    DROP TABLE IF EXISTS #AWAR_LOGIC;

    --1513 records in prod, uat matches, 4 minutes to populate this temporary table though
    --SELECT * FROM #AWAR_LOGIC ORDER BY 1, 2, 3  -- matches production mostly

			/*Gather all of the special cases in the single temp table*/
      
			SELECT DISTINCT  PLCY_NBR,
			14.0000/34.0000 as ICP,
			'AWAR' AS TransactionInsurerCode
      --, AUDIT_NBR, ISNULL(is_procede, 0) AS is_procede
			INTO #AWAR_LOGIC
			FROM
			--EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS INNER JOIN  --this query returns nothing on uat as the records have been rekeyed
      EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING TDS INNER JOIN
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MSTR_PLCY_OID = MP.BE_ID INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TI ON TDS.TRANSACTION_INSURER_OID = TI.BE_ID
			WHERE LOB_CD IN ('C1A','ENERGY','ENER') AND CAST(INCEPT__1 AS DATETIME)  BETWEEN '10/01/2004' AND '05/31/2006' 
				AND TI.TRANSACTION_INSURER_CODE='AWAR'
			UNION
			SELECT DISTINCT  PLCY_NBR,
			21.5000/41.5000 as ICP,
			'AWAR' AS TransactionInsurerCode
      --, AUDIT_NBR, ISNULL(is_procede, 0) AS is_procede
			FROM
      EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING TDS INNER JOIN
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MSTR_PLCY_OID = MP.BE_ID INNER JOIN
				EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TI ON TDS.TRANSACTION_INSURER_OID = TI.BE_ID
			WHERE LOB_CD IN ('C1A','ENERGY','ENER') AND CAST(INCEPT__1 AS DATETIME)  BETWEEN '06/01/2006' AND '05/31/2007'
				AND TI.TRANSACTION_INSURER_CODE='AWAR'
			UNION
			SELECT DISTINCT PLCY_NBR,
			.80 as ICP,
			'AWAR' AS TransactionInsurerCode
      --, AUDIT_NBR, ISNULL(is_procede, 0) AS is_procede
			FROM
      EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING TDS INNER JOIN
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MSTR_PLCY_OID = MP.BE_ID INNER JOIN
			EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TI ON TDS.TRANSACTION_INSURER_OID = TI.BE_ID
			WHERE LOB_CD IN ('C1A','ENERGY','ENER') AND CAST(INCEPT__1 AS DATETIME)  BETWEEN '06/01/2007' AND '12/31/2007' 
				AND TI.TRANSACTION_INSURER_CODE='AWAR'
			UNION
			-- New addition as per Marshall for AWAR and incept dates between 10/1/2004 and 12/31/2007 (inclusive)
			-- ICP is based on % of premium ceded by policy so it can't be done at the transaction level as per above ICP derivation
			SELECT DISTINCT Final_ICP.PLCY_NBR,
				CASE 
					WHEN TRANSACTION_INSURER_CODE ='AWAE' THEN 0.85 
					WHEN TRANSACTION_INSURER_CODE='AWAC' THEN 1
					ELSE 
						Final_ICP.TransactionICP 
				END	as ICP,
				TRANSACTION_INSURER_CODE AS TransactionInsurerCode
        --, AUDIT_NBR, ISNULL(is_procede, 0) AS is_procede
			FROM
      EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING TDS INNER JOIN
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MSTR_PLCY_OID = MP.BE_ID INNER JOIN
      EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW MINS ON TDS.TRANSACTION_INSURER_OID = MINS.TRANSACTION_INSURER INNER JOIN
							  (
									SELECT      
										  plcy_nbr,
										  incept__1,
										  PremUSD,
										  CededPremUSD,
										  ROUND(CASE 
												WHEN ABS(PremUSD +  CededPremUSD) <= 1 THEN 0
												ELSE CASE WHEN (0.8 * PremUSD + 1 * CededPremUSD)/ (PremUSD +  CededPremUSD) <0 THEN 0 ELSE (0.8 * PremUSD + 1 * CededPremUSD)/ (PremUSD +  CededPremUSD) END
										  END,2)      as TransactionICP
									FROM
									(
									SELECT
										  plcy_nbr,
										  incept__1,
										  SUM(CASE WHEN PRMFLG.PREM_FLG_NAME='Y' AND RIFLAG.GROSS_RI_NAME='Gross' THEN TDS.TRANSACTION_AMOUNT__USD_ ELSE 0 END)  as PremUSD,
										  SUM(CASE WHEN PRMFLG.PREM_FLG_NAME='Y' AND RIFLAG.GROSS_RI_NAME='RI' THEN TDS.TRANSACTION_AMOUNT__USD_ ELSE 0 END)  as CededPremUSD
									FROM
                      EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING TDS INNER JOIN
			                EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MSTR_PLCY_OID = MP.BE_ID INNER JOIN
			                EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TI ON TDS.TRANSACTION_INSURER_OID = TI.BE_ID INNER JOIN
										  EDW_PREPROD.dbo.MAP_GROSS_RI RIFLAG ON TDS.GROSS_RI_OID=RIFLAG.BE_ID AND RIFLAG.END_DATE='12/31/9999' INNER JOIN
										  EDW_PREPROD.dbo.MAP_PREMIUM_FLAG PRMFLG ON TDS.PREM_FLG_OID=PRMFLG.BE_ID AND PRMFLG.END_DATE='12/31/9999'
									WHERE
										  TI.TRANSACTION_INSURER_CODE='AWAR'
										  AND MP.INCEPT__1 BETWEEN '10/1/2004' and '12/31/2007'
									group by 
										  plcy_nbr,
										  MP.INCEPT__1
									) T1  
							  ) Final_ICP ON MP.PLCY_NBR=Final_ICP.PLCY_NBR
	  


		/*
		--Vl.Savchuk - Disabled by recomendation from TomP
    DROP TABLE IF EXISTS #TEMP_ICP;

    --894 records in prod, uat matches
    --SELECT * FROM #TEMP_ICP ORDER BY 1, 2  -- matches production

			-- special cases at PolicyLevel
			select distinct PLCY_NBR,
				ICPValue as ICP
			INTO #TEMP_ICP
			FROM
				EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING TDS INNER JOIN
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MSTR_PLCY_OID collate database_default=MP.BE_ID INNER JOIN
				EDW_STAGING.dbo.STG_Policy_ICP_SpecialCases SC ON MP.PLCY_NBR collate database_default=SC.PolicyReferenceID                 
			UNION
			-- lex 2004
			SELECT DISTINCT plcy_nbr
			,0 as ICP
			FROM
				EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING TDS INNER JOIN
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MSTR_PLCY_OID=MP.BE_ID INNER JOIN
				EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TI ON TDS.TRANSACTION_INSURER_OID=TI.BE_ID
			WHERE PLCY_PROD_SECT_CD collate database_default IN (SELECT SectionCode FROM EDW_STAGING.genius.productgroup WHERE (SectionName like '%Lexington%') OR (ProductDepartmentName like '%Lexington%')) AND ASSMD_DIRECT_CD='A' AND (CAST(INCEPT__1 AS DATETIME) BETWEEN '07/01/2004' AND '12/31/2004')
		*/


	  
		    
			/*Procede TDS Table */
			/* Update ICP in the corresponding TDS tables based on the Process */			
				-- Main Update first
				Update 
					--EDW_Staging.Procede.TDS_CLAIM_PROCEDE_RI 
          EDW_PREPROD.whsusr.RS_DIRECT_CLAIM
				Set 
        --SELECT DIRECT_MSTR_PLCY_OID, TRANSACTION_REFERENCE, STATSHEADERSEQ, STATSSECTIONSEQ, CLM_TXN_HDR, CLM_TXN_AMT,
					TransactionICP=   
				case when TRANSACTION_INS_CD = 'AWAU' then
					case 
					  when CONVERT(DATETIME,INCEPT__1) < '01/01/2008' then  0.85
					  when CONVERT(DATETIME,INCEPT__1) > '12/31/2007' then  0.7 
					  else 0
					end
				when TRANSACTION_INS_CD in ( 'NUIC' , 'AWNAC') then
                    case
                       when CONVERT(DATETIME,INCEPT__1) >= '12/31/2006' and  RISK_LOC_ST_CD = 'FL' then  0.50
                       when CONVERT(DATETIME,INCEPT__1) < '01/01/2008'  and  RISK_LOC_ST_CD <> 'FL' then  0.85 
                       when CONVERT(DATETIME,INCEPT__1) > '12/31/2007'  and  RISK_LOC_ST_CD <> 'FL' then  0.70 
                       else 0
                    end
                 when TRANSACTION_INS_CD = 'AWRE' then
                    case
                        when CONVERT(DATETIME,INCEPT__1) < '01/01/2008'  and  RISK_LOC_ST_CD <> 'FL' then  0.85 
                        when CONVERT(DATETIME,INCEPT__1) > '02/29/2008' and  RISK_LOC_ST_CD = 'FL'  then  0.50 
                        when CONVERT(DATETIME,INCEPT__1) > '02/29/2008' and  RISK_LOC_ST_CD <> 'FL'  then  0.70 
                        else 0
                    end
                  when TRANSACTION_INS_CD in ( 'CIC', 'CSIC', 'PRIC', 'GAIC') then
                     case
                         when CONVERT(DATETIME,INCEPT__1) < '10/20/2008' then  0 
                         when CONVERT(DATETIME,INCEPT__1) >= '10/20/2008' and  RISK_LOC_ST_CD = 'FL'  then  0.50 
                         when CONVERT(DATETIME,INCEPT__1) >= '10/20/2008' and  RISK_LOC_ST_CD <> 'FL'  then  0.70 
                         else 0
                     end
                  when TRANSACTION_INS_CD in ( 'DNA') then
					case when RISK_LOC_CTRY_CD = 'CANAD' then -- Canada Specific ICP
						case
							when CONVERT(DATETIME,INCEPT__1) < '01/01/2013' then  0.25 
							else 0.70
						end
					else
						case
							when CONVERT(DATETIME,INCEPT__1) < '10/20/2008' then  0 
							when CONVERT(DATETIME,INCEPT__1) >= '10/20/2008' and  RISK_LOC_ST_CD = 'FL'  then  0.50 
							when CONVERT(DATETIME,INCEPT__1) >= '10/20/2008' and  RISK_LOC_ST_CD <> 'FL'  then  0.70 
							else 0
						end
					end
                  when TRANSACTION_INS_CD in ( 'DSI') then
                     case
                          when CONVERT(DATETIME,INCEPT__1) < '10/20/2008' then  0 
                          when CONVERT(DATETIME,INCEPT__1) >= '10/20/2008' and  CONVERT(DATETIME,INCEPT__1) < '01/01/2010' then  0.63
                          when CONVERT(DATETIME,INCEPT__1) >= '01/01/2010' then  0.70 
                          else 0
                      end
                  when TRANSACTION_INS_CD in ( 'AWAR') then -- aw europe re
                      case
                          WHEN  CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004' AND '09/30/2005' THEN 35.0000/55.0000
                          WHEN  CAST(INCEPT__1 AS DATETIME)  BETWEEN '10/01/2005' AND '03/31/2006' THEN 45.0000/65.0000
                          WHEN  CAST(INCEPT__1 AS DATETIME)  BETWEEN '04/01/2006' AND '10/31/2006' THEN 35.0000/55.0000
                          WHEN  CAST(INCEPT__1 AS DATETIME)  < '10/01/2004' THEN 0.8500
                          WHEN  CAST(INCEPT__1 AS DATETIME)  BETWEEN '10/01/2004' AND '1/1/2008'  THEN 25.0000/45.0000
                          WHEN  CAST(INCEPT__1 AS DATETIME)  > '12/31/2007' THEN 0.85
                          else 0
                      end
                  when TRANSACTION_INS_CD in ( 'AWAE') then -- aw europe
                      case
                          when CAST(INCEPT__1 AS DATETIME)  < '1/1/2008' THEN 0.85
                          when CAST(INCEPT__1 AS DATETIME)  > '12/31/2007' THEN 0.85  
                          else 0  
                      END
                  when TRANSACTION_INS_CD in ( 'AWSP') then -- singapore
                      case 
                          when CAST(INCEPT__1 AS DATETIME)  > '12/31/2007' THEN 0.85
                          else 0
                       end
                  WHEN TRANSACTION_INS_CD IN ('AWSW') THEN 0 -- switzerland
                  WHEN TRANSACTION_INS_CD IN ('AWLB') THEN 0 -- labuan
                  WHEN TRANSACTION_INS_CD IN ('AWAS','AWLL','AWAL') THEN 0 -- hk
                  WHEN TRANSACTION_INS_CD IN ('AWAC','AWTC') THEN 1.0 -- bda, bda trade credit
                  ELSE 0
                  END,
                  
                  TransactionICPFLAG=
                      CASE
                         WHEN CAST(INCEPT__1 AS DATETIME)>'12/31/2007' THEN 'Gross'
                         ELSE 'Net'
                      END 
                      
                  FROM
                  --EDW_Staging.Procede.TDS_CLAIM_PROCEDE_RI TDS INNER JOIN
                  EDW_PREPROD.whsusr.RS_DIRECT_CLAIM TDS INNER JOIN
                  EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MSTR_PLCY_OID = MP.BE_ID  Collate SQL_Latin1_General_CP1_CI_AS
				          WHERE TDS.accounting_period_date = @accounting_period_for_load
				  AND (TDS.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(TDS.accounting_period_date, TDS.insert_datetime, @builds_count) = 1 )
                  AND ISNULL(TDS.is_procede, 0) = 1  -- procede records only
				
	

				/*Update AWAR special cases in the procede TDS table*/
				UPDATE  
					EDW_PREPROD.whsusr.RS_DIRECT_CLAIM
				SET 
					[TRANSACTIONICP] = ICP
				FROM
				EDW_PREPROD.whsusr.RS_DIRECT_CLAIM TDS 
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MSTR_PLCY_OID = MP.BE_ID  Collate SQL_Latin1_General_CP1_CI_AS
				INNER JOIN #AWAR_LOGIC TEMP on TEMP.PLCY_NBR = MP.PLCY_NBR  Collate SQL_Latin1_General_CP1_CI_AS 
				WHERE TDS.accounting_period_date = @accounting_period_for_load
		AND (TDS.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(TDS.accounting_period_date, TDS.insert_datetime, @builds_count) = 1 )
        AND ISNULL(TDS.is_procede, 0) = 1  -- procede records only
		AND TEMP.TransactionInsurerCode='AWAR' AND MP.INSRD_CD='AWAR'

		/*
		--Vl.Savchuk - Disabled by recomendation from TomP
				/*Update special cases in the procede TDS table*/
				UPDATE  
					EDW_PREPROD.whsusr.RS_DIRECT_CLAIM
				SET 
					[TRANSACTIONICP] = ICP
				FROM
				EDW_PREPROD.whsusr.RS_DIRECT_CLAIM TDS 
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MSTR_PLCY_OID = MP.BE_ID  Collate SQL_Latin1_General_CP1_CI_AS
				INNER JOIN #TEMP_ICP TEMP on TEMP.PLCY_NBR = MP.PLCY_NBR  Collate SQL_Latin1_General_CP1_CI_AS
			  WHERE TDS.accounting_period_date = @accounting_period_for_load
		AND TDS.insert_datetime >= @build_start_datetime
        AND ISNULL(TDS.is_procede, 0) = 1  -- procede records only
		*/
			
    --END of code migrated from proc EDW_Staging.SSIS.usp_STG_Transaction_Icp_Common

    --START of code migrated from proc SRC_DRW_DB.[SSIS].[usp_DRW_Post_Build_RS_DIRECT_CLAIM]


-- Lloyds ICP

--UPDATE
--      EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN
--SET
--      TRANSACTIONICP=T2.TransactionICP
--FROM
--     EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN  T1 INNER JOIN
--      EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL 
--            ON T1.DIRECT_MSTR_PLCY_OID=POL.BE_ID INNER JOIN
--            (
--            select 
--            PolicyNumber,ICPFlag,Department,DepartmentCode,BusinessType,Branch,InceptionDate ,
--            case 
--            when 
--             ICPFlag = 'N'
--            then 
--             0 
--            else 
--            case when Branch = 'AWAC London Lloyds' then
--            case when InceptionDate <= '12/31/2012' then 0.5 else 0.3 end
--            when Branch in ('AWAC Singapore Lloyds','AWAC Singapore Lloyds Delta') then 
--             case when InceptionDate <= '12/31/2012' then 0.5 else 
--              case when ProductGroup = 'PROPERTY' then 0.273
--              else 0.3 end  
--              end
--            end
--            end as TransactionICP
--            from EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
--            where 1=1 and
--            BusinessType = 'direct'
--            ) T2
--            ON POL.PLCY_NBR=T2.PolicyNumber
					

 ;WITH openbox_ICP_FLAG AS (
					SELECT DISTINCT
								p.sPolicyReference, p.nYearOfAccount,
                                PS.ssectionreference ,
                                CASE WHEN ps.lICPCededKey = 2 THEN 'Y'
                                     ELSE 'N'
                                END AS lICPCededKey
                       FROM     SRC_LLOYDS_DB.dbo.PolicySection PS
                                JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PA.lPolicyActivityKey = PS.lPolicyActivityKey
                                JOIN SRC_LLOYDS_DB.dbo.Policy P ON P.lActivePolicyActivityKey = PA.lPolicyActivityKey
    )

	,GENIUS_ICP_FLAG AS (
		  SELECT  DISTINCT
							LTRIM(RTRIM(MAPORF)) COLLATE Latin1_General_CI_AI AS PolicyNumber ,
							MYCO07,
							CASE WHEN MYCO07 = '' THEN 'N'
								 ELSE MYCO07
							END AS ICP
					FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
							INNER JOIN SRC_GENIUS_DB.dbo.ZUCODF00_Coverage zuco ON zuma.MAMANU = zuco.COMANU
																  AND zuma.MAMASE = zuco.COMASE
							INNER JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 zum0 ON zuco.COMANU = zum0.M0MANU
																  AND zuco.COMASE = zum0.M0MASE
																  AND zuco.COCVSQ = zum0.M0CVSQ
							INNER JOIN SRC_GENIUS_DB.dbo.ZUMYDF00 zumy ON zum0.M0EDSG = zumy.MYEDSG
					WHERE   ( zuma.MACNCD IN ( 'AWLL' , 'AWAL') )
							AND ( ( zuco.COCTCO = 'OCC'
									AND MAMAPC LIKE 'casp%'
									AND MYEDDC = 'GBED1P'
								  )
								  OR ( MAMAPC IN ( 'CASG', 'CASH' )
									   AND COCTCO = 'DATA'
									   AND MYEDDC = 'GBED1P'
									 )
								)
	)

	UPDATE RDC SET TRANSACTIONICP=icp.lossicp
	--SELECT  DISTINCT mpd.PLCY_NBR,mpd.UW__1, mpd.INSRD_CD,OIF.lICPCededKey,gif.ICP , rdc.accounting_period_date, RDC.TRANSACTIONICP , icp.lossicp
	FROM EDW_PREPROD.[WHSUSR].RS_DIRECT_CLAIM RDC (NOLOCK) 
	LEFT JOIN EDW_PREPROD..MAP_POLICY_DIRECT MPD ON MPD.BE_ID=RDC.DIRECT_MSTR_PLCY_OID-- AND MPD.END_DATE='9999-12-31
	LEFT JOIN openbox_ICP_FLAG OIF ON OIF.ssectionreference=mpd.SECT_TYPE COLLATE DATABASE_DEFAULT
	LEFT JOIN GENIUS_ICP_FLAG GIF	   ON GIF.PolicyNumber=mpd.PLCY_NBR
	OUTER APPLY EDW_PREPROD..GET_TIRS_ICP( MPD.INSRD_CD,'n/a',mpd.UW__1,COALESCE(OIF.lICPCededKey,gif.ICP) ) ICP
	WHERE 
	--AND ISNULL(RDC.TRANSACTIONICP,0)<>ISNULL(icp.lossicp,0)
	RDC.accounting_period_date = @accounting_period_for_load --'2021-04-01 00:00:00.000'
	AND (RDC.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RDC.accounting_period_date, RDC.insert_datetime, @builds_count) = 1 )
	AND MPD.INSRD_CD IN ('AWLL','AWAL')
	-- US Icp updates

        update rdc
        set transactionicp = 0
        FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rdc
            INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol on rdc.DIRECT_MSTR_PLCY_OID = pol.BE_ID
        where rdc.accounting_period_date = @accounting_period_for_load --'2021-04-01 00:00:00.000'
		AND (rdc.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdc.accounting_period_date, rdc.insert_datetime, @builds_count) = 1 )
		AND pol.INSRD_CD in ('AWAU','AWRE','DNA','DSI','CIC','CSIC','PRIC','GAIC','AWSIC','AWSLIC','NUIC','VCVCR','VCVES','VCVRE','VCVRM','VSIC')
        and year(pol.INCEPT__1) >= 2018
        

--EDW-5457 mprove Post Build ICP Updates
DECLARE @DIRECT_MSTR_PLCY_OID VARCHAR(30),
        @MSTR_PLCY_CD varchar(255)

DECLARE rsRSC CURSOR
FOR
        select distinct rdc.DIRECT_MSTR_PLCY_OID,ATT_PLCY.MSTR_PLCY_CD
        FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rdc
            INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol on RDC.DIRECT_MSTR_PLCY_OID = pol.BE_ID
            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON POL.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999'
        where rdc.accounting_period_date = @accounting_period_for_load --'2021-04-01 00:00:00.000'
		AND (rdc.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdc.accounting_period_date, rdc.insert_datetime, @builds_count) = 1 )
		AND pol.INSRD_CD in ('AWAU','AWRE','DNA','DSI','CIC','CSIC','PRIC','GAIC','AWSIC','AWSLIC','NUIC','VCVCR','VCVES','VCVRE','VCVRM','VSIC')
        and year(pol.INCEPT__1) = 2017


OPEN rsRSC  
FETCH NEXT FROM rsRSC INTO @DIRECT_MSTR_PLCY_OID, @MSTR_PLCY_CD

WHILE @@FETCH_STATUS = 0 
    BEGIN
        
        UPDATE rs
        set TRANSACTIONICP = 0
        FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rs
        WHERE rs.DIRECT_MSTR_PLCY_OID = @DIRECT_MSTR_PLCY_OID
        and (select  max(rs1.transactionicp)
                        FROM  EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs1
                            INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol1 on rs1.DIRECT_MSTR_PLCY_OID = pol1.BE_ID
                            INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY1 ON POL1.MSTR_PLCY_CD = ATT_PLCY1.MSTR_PLCY_CD AND ATT_PLCY1.END_DATE = '12/31/9999'
                            LEFT JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM1 ON rs1.CLM_SECT_OID = CLM1.CLM_SECT
                        WHERE ATT_PLCY1.MSTR_PLCY_CD = @MSTR_PLCY_CD and CLM1.CLM_SECT is null
                        
                         ) = 0    
                         AND rs.accounting_period_date = @accounting_period_for_load
						 AND (rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
        FETCH NEXT FROM rsRSC INTO @DIRECT_MSTR_PLCY_OID, @MSTR_PLCY_CD
    END
CLOSE rsRSC
DEALLOCATE rsRSC
--

 /* Below statements are used update ICP of Bespoke policies to 0 expect EUC ('PROGRAMMES','AFFINITY') */
		UPDATE  rdc
		SET		TransactionICP = 0
		FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rdc
		JOIN	EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol on rdc.DIRECT_MSTR_PLCY_OID = pol.BE_ID
		WHERE   pol.PLCY_PROD_DEPT_NAME = 'Bespoke'
		AND     rdc.L03 = 'CCL0101'
		AND     rdc.MBU IN ('LYC')
		AND     rdc.accounting_period_date = @accounting_period_for_load 
		AND (rdc.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdc.accounting_period_date, rdc.insert_datetime, @builds_count) = 1 )

		UPDATE  rdc
		SET		TransactionICP = 0
		FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rdc
		JOIN	EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol on rdc.DIRECT_MSTR_PLCY_OID = pol.BE_ID
		WHERE	pol.PLCY_PROD_DEPT_NAME = 'Bespoke'
		AND     rdc.L03 = 'CCL0101'
		AND     rdc.MBU IN ('EUC')
		AND     pol.PLCY_PROD_SECT_NAME NOT IN ('PROGRAMMES','AFFINITY')
		AND     rdc.accounting_period_date = @accounting_period_for_load 
		AND (rdc.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdc.accounting_period_date, rdc.insert_datetime, @builds_count) = 1 )

		UPDATE	rdc
        SET		TransactionICP = 0
        FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rdc
        JOIN	EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol on rdc.DIRECT_MSTR_PLCY_OID = pol.BE_ID
		WHERE	rdc.accounting_period_date = @accounting_period_for_load
		AND (rdc.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdc.accounting_period_date, rdc.insert_datetime, @builds_count) = 1 )
		AND pol.PLCY_PROD_DEPT_NAME = 'Cyber'
		AND		L01 IN('LSL', 'LSS') and L03 = 'CPL0302'

		-- Singopore Icp updates to 0 

		update rdc
        set transactionicp = 0
        FROM EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rdc
            INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol on rdc.DIRECT_MSTR_PLCY_OID = pol.BE_ID
        where rdc.accounting_period_date = @accounting_period_for_load 
		AND (rdc.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdc.accounting_period_date, rdc.insert_datetime, @builds_count) = 1 )
		AND pol.INSRD_CD in ('AWSP')

		/* Below statement are used to update ICP for Lloyds ES */

		UPDATE	rdc
		SET		[TRANSACTIONICP] = CASE WHEN BRANCH_CD IN ('LESL','LESB','LLYBDA') THEN 0.30 ELSE 0 END
		FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rdc
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK) ON mpd.BE_ID = rdc.DIRECT_MSTR_PLCY_OID
		WHERE	PROD_DEPT_CD = 'C2CY' AND [PROD_DEPT_NAME] = 'Cyber'
		AND L01 IN('LSL', 'LSS') and L03 = 'CPL0302'
		AND rdc.accounting_period_date =  @accounting_period_for_load

		/*End */

    --END of code migrated from proc SRC_DRW_DB.[SSIS].[usp_DRW_Post_Build_RS_DIRECT_CLAIM]


		/*Gather info for etl_controller*/
			
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

