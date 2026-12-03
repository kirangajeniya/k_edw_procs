-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_populate_DIRECT_UNDERWRITING_ICP


-- EXEC EDW_PREPROD.[dbo].[usp_populate_DIRECT_UNDERWRITING_ICP]
--12 minute runtime on uat...
--select * FROM etl.dbo.etl_controller where process_name LIKE '%usp_populate_DIRECT_UNDERWRITING_ICP%'

CREATE  PROCEDURE [dbo].[usp_populate_DIRECT_UNDERWRITING_ICP]
AS 

	/*****************************************************************************
	**		Name:	dbo.usp_populate_DIRECT_UNDERWRITING_ICP
	**		Desc:	
	**		Tables:  
	**			EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING
	**
	** 			This proc runs as part of the EDW1 build and sets the ICP values
	**
	**	Date:		    Author:			         Description:
	**	----------	------------	       ---------------------------------------
	**	2021-04-15  Robert Mc Gonigle    Initial creation as part of EDW2 Genius integration.
	**	2022-01-18  Pavan Modem			 Updates to include ICP logic for MinimudecededPremium source Key - 16 
     **   2024-10-21  SnGaikwad			 Updated logic to put ICP on Bespoke policies(with MBU 'EUC') that have â€˜Affinityâ€™ and â€˜Programmesâ€™ as â€˜Section Nameâ€™.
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

        UPDATE  RSDU
        SET   
        --SELECT DISTINCT
        --RSDU.source_key, MP.PLCY_NBR, rsdu.accounting_period_date,Transaction_Insurer_Code,INCEPT__1,mt.K1PERIOD_OF_TIME,
        TransactionICP = 
          CASE 
		        WHEN Transaction_Insurer_Code = 'AWAU'
			        THEN CASE 
                WHEN CONVERT(DATETIME, INCEPT__1) < '01/01/2008'
                THEN 0.85
                WHEN CONVERT(DATETIME, INCEPT__1) > '12/31/2007'
                THEN 0.7
                ELSE 0
              END
			WHEN Transaction_Insurer_Code IN ('AWNAC', 'NUIC')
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
				 
			  WHEN Transaction_Insurer_Code in ('AWRE', 'AWIC')
			  THEN CASE WHEN CONVERT(DATETIME , INCEPT__1) > '02/29/2008'
			   AND RISK_LOC_ST_CD = 'FL'
			   THEN 0.50
			   WHEN CONVERT(DATETIME , INCEPT__1) > '02/29/2008'
			    AND RISK_LOC_ST_CD <> 'FL'
			   THEN 0.70
			   ELSE 0
			   END
			   
         WHEN Transaction_Insurer_Code IN ( 'DNA' , 'CIC' , 'CSIC' , 'PRIC' , 'GAIC', 'AWSIC' )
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
			   
			   WHEN Transaction_Insurer_Code IN ( 'DSI','AWSLIC' )
			   THEN CASE WHEN CONVERT(DATETIME , INCEPT__1) < '10/20/2008'
			   THEN 0
			   WHEN CONVERT(DATETIME , INCEPT__1) >= '10/20/2008'
			    AND CONVERT(DATETIME , INCEPT__1) < '01/01/2010'
			   THEN 0.63
			   WHEN CONVERT(DATETIME , INCEPT__1) >= '01/01/2010'
			   THEN 0.70
			   ELSE 0
			  END
          
       WHEN Transaction_Insurer_Code <> 'AWAE' AND mt.K1PERIOD_OF_TIME >='1/1/2018' THEN 0
			 WHEN Transaction_Insurer_Code = 'AWAE' THEN 0.85
       END,
                transactionICPFLAG = CASE WHEN CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                                          THEN 'Gross'
                                          ELSE 'Net'
                                     END
        --INTO #FirstICP
        FROM    EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING RSDU
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON RSDU.DIRECT_MSTR_PLCY_OID = MP.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TI ON RSDU.TRANSACTION_INSURER_OID = TI.BE_ID
                --LEFT JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON RSDU.CLM_SECT_OID = CLM.CLM_SECT and CLM.end_date = '12/31/9999'
				LEFT JOIN EDW_PREPROD..MAP_TIME MT ON RSDU.REPORTING_DAY__OID = MT.BE_ID
        --WHERE RSDU.accounting_period_date = '2021-03-01 00:00:00.000'--@accounting_period_for_load
        WHERE RSDU.accounting_period_date = @accounting_period_for_load
		AND (RSDU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSDU.accounting_period_date, RSDU.insert_datetime, @builds_count) = 1 )
        AND RSDU.source_key = 3 -- Dragon Only
        --START of code migrated from proc [EDW_Staging].SSIS.[usp_STG_Transaction_Icp]

        UPDATE  RSDU
        SET   
        --SELECT
        --RSDU.source_key, MP.PLCY_NBR, 
          TransactionICP = CASE
							WHEN (
								Transaction_Insurer_Code IN (
								'AWAU',
								'AWRE',
								'DNA',
								'DSI',
								'CIC', 'CSIC', 'PRIC', 'GAIC', 'AWSIC','AWSLIC' ,
								'NUIC'
								) AND CLM.CLM_SECT is null and mt.K1PERIOD_OF_TIME >='1/1/2018'
							) THEN 0
							WHEN Transaction_Insurer_Code = 'AWAU'
                                      THEN CASE WHEN PLCY_PROD_SECT_CD COLLATE database_default IN (
                                                     SELECT SectionCode
                                                --     FROM   EDW_STAGING.dbo.stg_cbe_productgroup
                                                     FROM   EDW_STAGING.genius.productgroup
                                                 WHERE  ( SectionName LIKE '%Lexington%' )
                                                            OR ( ProductDepartmentName LIKE '%Lexington%' ) )
                                                     AND ASSMD_DIRECT_CD = 'A'
                                                     AND ( CAST(INCEPT__1 AS DATETIME) BETWEEN '07/01/2004'
                                                              AND
                                                              '12/31/2004' )
                                                THEN 0
                                                WHEN CONVERT(DATETIME, INCEPT__1) < '01/01/2008'
                                                THEN 0.85
                                                WHEN CONVERT(DATETIME, INCEPT__1) > '12/31/2007'
                                                THEN 0.7
                                                ELSE 0
                                           END
                                      WHEN Transaction_Insurer_Code IN (
                                           'NUIC', 'AWNAC' )
                                      THEN CASE WHEN PLCY_PROD_SECT_CD COLLATE database_default IN (
                                                     SELECT SectionCode
                                                     --FROM   EDW_STAGING.dbo.stg_cbe_productgroup
                                                     FROM   EDW_STAGING.genius.productgroup
                                                     WHERE  ( SectionName LIKE '%Lexington%' )
                                                            OR ( ProductDepartmentName LIKE '%Lexington%' ) )
                                                     AND ASSMD_DIRECT_CD = 'A'
                                                     AND ( CAST(INCEPT__1 AS DATETIME) BETWEEN '07/01/2004'
                                                              AND
                                                              '12/31/2004' )
                                                THEN 0
                                                WHEN CONVERT(DATETIME, INCEPT__1) >= '12/31/2006'
                                                     AND RISK_LOC_ST_CD = 'FL'
                                                THEN 0.50
                                                WHEN CONVERT(DATETIME, INCEPT__1) < '01/01/2008'
                                                     AND RISK_LOC_ST_CD <> 'FL'
                                                THEN 0.85
                                                WHEN CONVERT(DATETIME, INCEPT__1) > '12/31/2007'
                                                     AND RISK_LOC_ST_CD <> 'FL'
                                                THEN 0.70
                                                ELSE 0
                                           END
                                      WHEN Transaction_Insurer_Code = 'AWRE'
                                      THEN CASE WHEN CONVERT(DATETIME, INCEPT__1) < '01/01/2008'
                                                     AND RISK_LOC_ST_CD <> 'FL'
                                                THEN 0.85
                                                WHEN CONVERT(DATETIME, INCEPT__1) > '02/29/2008'
                                                     AND RISK_LOC_ST_CD = 'FL'
                                                THEN 0.50
                                                WHEN CONVERT(DATETIME, INCEPT__1) > '02/29/2008'
                                                     AND RISK_LOC_ST_CD <> 'FL'
                                                THEN 0.70
                                                ELSE 0
                                           END
                                      WHEN Transaction_Insurer_Code IN ( 'CIC',
                                                              'CSIC', 'PRIC',
                                                              'GAIC' )
                                      THEN CASE WHEN CONVERT(DATETIME, INCEPT__1) < '10/20/2008'
                                                THEN 0
                                                WHEN CONVERT(DATETIME, INCEPT__1) >= '10/20/2008'
                                                     AND RISK_LOC_ST_CD = 'FL'
                                                THEN 0.50
                                                WHEN CONVERT(DATETIME, INCEPT__1) >= '10/20/2008'
                                                     AND RISK_LOC_ST_CD <> 'FL'
                                                THEN 0.70
                                                ELSE 0
                                           END
                                      WHEN Transaction_Insurer_Code IN ( 'DNA' )
                                      THEN CASE WHEN RISK_LOC_CTRY_CD = 'CANAD'
                                                THEN  -- Canada Specific ICP
                                                     CASE WHEN CONVERT(DATETIME, INCEPT__1) < '01/01/2013'
                                                          THEN 0.25
                                                          ELSE 0.70
                                                     END
                                                ELSE CASE WHEN CONVERT(DATETIME, INCEPT__1) < '10/20/2008'
                                                          THEN 0
                                                          WHEN CONVERT(DATETIME, INCEPT__1) >= '10/20/2008'
                                                              AND RISK_LOC_ST_CD = 'FL'
                                                          THEN 0.50
                                                          WHEN CONVERT(DATETIME, INCEPT__1) >= '10/20/2008'
                                                              AND RISK_LOC_ST_CD <> 'FL'
                                                          THEN 0.70
                                                          ELSE 0
                                                     END
                                           END
                                      WHEN Transaction_Insurer_Code IN ( 'DSI' )
                                      THEN CASE WHEN CONVERT(DATETIME, INCEPT__1) < '10/20/2008'
                                                THEN 0
                                                WHEN CONVERT(DATETIME, INCEPT__1) >= '10/20/2008'
                                                     AND CONVERT(DATETIME, INCEPT__1) < '01/01/2010'
                                                THEN 0.63
                                                WHEN CONVERT(DATETIME, INCEPT__1) >= '01/01/2010'
                                                THEN 0.70
                                                ELSE 0
                                           END
                                      WHEN Transaction_Insurer_Code IN (
                                           'AWAR' )
                                      THEN -- aw europe re
                                           CASE WHEN LOB_CD IN ( 'C1A',
                                                              'ENERGY', 'ENER' )
                                                     AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                              AND
                                                              '05/31/2006'
                                                THEN 14.0000 / 34.0000
                                                WHEN LOB_CD IN ( 'C1A',
                                                              'ENERGY', 'ENER' )
                                                     AND CAST(INCEPT__1 AS DATETIME) BETWEEN '06/01/2006'
                                                              AND
                                                              '05/31/2007'
                                                THEN 21.5000 / 41.5000
                                                WHEN LOB_CD IN ( 'C1A',
                                                              'ENERGY', 'ENER' )
                                                     AND CAST(INCEPT__1 AS DATETIME) BETWEEN '06/01/2007'
                                                              AND
                                                              '12/31/2007'
                                                THEN .80
                                                WHEN CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                              AND
                                                              '09/30/2005'
                                                THEN 35.0000 / 55.0000
                                                WHEN CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2005'
                                                              AND
                                                              '03/31/2006'
                                                THEN 45.0000 / 65.0000
                                                WHEN CAST(INCEPT__1 AS DATETIME) BETWEEN '04/01/2006'
                                                              AND
                                                              '10/31/2006'
                                                THEN 35.0000 / 55.0000
                                                WHEN CAST(INCEPT__1 AS DATETIME) < '10/01/2004'
                                                THEN 0.8500
                                                WHEN CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                              AND
                                                              '12/31/2007'
                                                THEN 25.0000 / 45.0000
                                                WHEN CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                                                THEN 0.85
                                                ELSE 0
                                           END
                                      WHEN Transaction_Insurer_Code IN (
                                           'AWAE' )
                                      THEN 	 -- aw europe
                                           CASE WHEN CAST(INCEPT__1 AS DATETIME) < '1/1/2008'
                                                THEN 0.85
                                                WHEN CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                                                THEN 0.85
                                                ELSE 0
                                           END
                                      WHEN Transaction_Insurer_Code IN (
                                           'AWSP' )
                                      THEN	-- singapore
                                           CASE WHEN CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                                                THEN 0.85
                                                ELSE 0
                                           END
                                      WHEN Transaction_Insurer_Code IN (
                                           'AWSW' ) THEN 0 -- switzerland
                                      WHEN Transaction_Insurer_Code IN (
                                           'AWLB' ) THEN 0 -- labuan
                                      WHEN Transaction_Insurer_Code IN (
                                           'AWAS', 'AWLL', 'AWAL' ) THEN 0 -- hk
                                      WHEN Transaction_Insurer_Code IN (
                                           'AWAC', 'AWTC' ) THEN 1.0 -- bda, bda trade credit
                                      ELSE 0
                                 END ,
                transactionICPFLAG = CASE WHEN CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                                          THEN 'Gross'
                                          ELSE 'Net'
                                     END
        --INTO #FirstICP
        FROM    EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING RSDU
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON RSDU.DIRECT_MSTR_PLCY_OID = MP.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TI ON RSDU.TRANSACTION_INSURER_OID = TI.BE_ID
                LEFT JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON RSDU.CLM_SECT_OID = CLM.CLM_SECT and CLM.end_date = '12/31/9999'
				LEFT JOIN EDW_PREPROD..MAP_TIME MT ON RSDU.REPORTING_DAY__OID = MT.BE_ID
        WHERE RSDU.accounting_period_date = @accounting_period_for_load
		AND ( RSDU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSDU.accounting_period_date, RSDU.insert_datetime, @builds_count) = 1 )
        AND RSDU.source_key <> 3 -- everything except Dragon
	      --AND MP.PLCY_NBR = '0304-9961/1513272'
        

			-- special cases
        UPDATE  EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING
        SET     TransactionICP = ICPValue
        FROM    EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING RSDU
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON RSDU.DIRECT_MSTR_PLCY_OID COLLATE database_default = MP.BE_ID
                INNER JOIN EDW_STAGING.dbo.STG_Policy_ICP_SpecialCases SC ON MP.PLCY_NBR COLLATE database_default = SC.PolicyReferenceID
        WHERE RSDU.accounting_period_date = @accounting_period_for_load
		AND ( RSDU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSDU.accounting_period_date, RSDU.insert_datetime, @builds_count) = 1 )

  
    --END of code migrated from proc [EDW_Staging].SSIS.[usp_STG_Transaction_Icp]

    --START of code migrated from proc EDW_PREPROD.dbo.usp_load_rs_direct_underwriting_openbox
        -- Lloyds ICP Updates
        UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
        SET     TRANSACTIONICP = T2.TransactionICP
        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING T1
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON T1.DIRECT_MSTR_PLCY_OID = POL.BE_ID
                INNER JOIN ( SELECT PolicyNumber ,
                                    ICPFlag ,
                                    Department ,
                                    DepartmentCode ,
                                    BusinessType ,
                                    Branch ,
                                    InceptionDate ,
                                    CASE WHEN ICPFlag = 'N' THEN 0
                                         ELSE CASE WHEN Branch = 'AWAC London Lloyds'
                                                   THEN CASE WHEN YOA < '2013'
                                                             THEN 0.5
                                                             WHEN YOA = '2013'
                                                             THEN 0.3
                                                             WHEN YOA >= '2014'
                                                             THEN 0.45
                                                             ELSE 0.99
                                                        END
                                                   WHEN Branch IN (
                                                        'AWAC Singapore Lloyds',
                                                        'AWAC Singapore Lloyds Delta' )
                                                   THEN CASE WHEN YOA < '2013'
                                                             THEN 0.5
                                                             WHEN YOA = '2013'
                                                             THEN 0.273
                                                             WHEN YOA >= '2014'
                                                             THEN 0.45
                                                             ELSE 0.99
                                                        END
                                              END
                                    END AS TransactionICP
                             FROM   EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
                             WHERE  1 = 1
                                    AND BusinessType = 'direct'
                                    AND SectionStatus <> 'Void'
                           ) T2 ON POL.PLCY_NBR = T2.PolicyNumber
                           WHERE T1.accounting_period_date = @accounting_period_for_load
								AND ( T1.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(T1.accounting_period_date, T1.insert_datetime, @builds_count) = 1 )

       --END of code migrated from proc EDW_PREPROD.dbo.usp_load_rs_direct_underwriting_openbox

    --START of code migrated from proc EDW_PREPROD.dbo.usp_post_build_rs_direct_underwriting

		-- RS ICP updates for AWSP from .85 to 0 -- Pavan Modem 01/24/2020
        UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
        SET     TRANSACTIONICP = '0' --'0.85'
        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW ins ON ins.BE_ID = rs.TRANSACTION_INSURER_OID
        WHERE	rs.accounting_period_date = @accounting_period_for_load
				AND ( rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND ins.TRANSACTION_INSURER_CODE = 'AWSP'
                AND ( TRANSACTIONICP IS  NULL
                      OR TRANSACTIONICP != '0'
                    )
          --AND rs.accounting_period_date >= '1/1/2020' 

        UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
        SET     TRANSACTIONICP = '0'
        FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW ins ON ins.BE_ID = rs.TRANSACTION_INSURER_OID
        WHERE   rs.accounting_period_date = @accounting_period_for_load
				AND ( rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
				AND ins.TRANSACTION_INSURER_CODE = 'AWAS'
        


-- Lloyds ICP Updates	
		--commented out LOOKUP_LLOYDS_OPENBOX logic because this table gets populated later in the build, causing timing delays

        --UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
        --SET     TRANSACTIONICP = T2.TransactionICP
        --FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING T1
        --        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON T1.DIRECT_MSTR_PLCY_OID = POL.BE_ID
        --        INNER JOIN ( SELECT PolicyNumber ,
        --                            ICPFlag ,
        --                            Department ,
        --                            DepartmentCode ,
        --                            BusinessType ,
        --                            Branch ,
        --                            InceptionDate ,
        --                            CASE 
								--		WHEN YOA = '2016'  THEN .3		
								--		WHEN ICPFlag = 'N' THEN 0
        --                                 ELSE 
								--			CASE WHEN Branch = 'AWAC London Lloyds'
        --                                           THEN CASE WHEN YOA < '2013'
        --                                                     THEN 0.5
        --                                                     WHEN YOA = '2013'
        --                                                     THEN 0.3
        --                                                     WHEN YOA  IN ( '2014','2015')
        --                                                     THEN 0.45
        --                                                     ELSE 0.99
        --                                                END
        --                                           WHEN Branch IN (
        --                                                'AWAC Singapore Lloyds',
        --                                                'AWAC Singapore Lloyds Delta' )
        --                                           THEN CASE WHEN YOA < '2013'
        --                                                     THEN 0.5
        --                                                     WHEN YOA = '2013'
        --                                                     THEN 0.273
        --                                                     WHEN YOA IN ( '2014','2015')
        --                                                     THEN 0.45															 
        --                                                     ELSE 0.99
        --                                                END
        --                                      END
        --                            END AS TransactionICP
        --                     FROM   EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
        --                     WHERE  1 = 1
        --                            AND BusinessType = 'direct'
        --                            AND SectionStatus <> 'Void'
        --                   ) T2 ON POL.PLCY_NBR = T2.PolicyNumber

  ;WITH openbox_ICP_FLAG AS (
					SELECT DISTINCT
								--p.sPolicyNo,
								p.sPolicyReference, p.nYearOfAccount,
                                PS.ssectionreference ,
                                CASE WHEN ps.lICPCededKey = 2 THEN 'Y'
                                     ELSE 'N'
                                END AS lICPCededKey
                       FROM     SRC_LLOYDS_DB.dbo.PolicySection PS
                                JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PA.lPolicyActivityKey = PS.lPolicyActivityKey
                                JOIN SRC_LLOYDS_DB.dbo.Policy P ON P.lActivePolicyActivityKey = PA.lPolicyActivityKey
						--WHERE Ps.ssectionreference='P03587F14AA'
						--WHERE p.sPolicyReference='P01474E11A'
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

	--SELECT l01, RSU.accounting_period_date, mpd.PLCY_NBR,OIF.nYearOfAccount,mpd.UW__1, mpd.SECT_TYPe, rsu.TRANSACTIONICP,OIF.lICPCededKey,gif.ICP, iCP.icpflag, icp.lossicp
	UPDATE rsu SET TRANSACTIONICP=icp.lossicp
	FROM EDW_PREPROD.[WHSUSR].RS_DIRECT_UNDERWRITING RSU (NOLOCK) 
	inner JOIN EDW_PREPROD..MAP_POLICY_DIRECT MPD ON MPD.BE_ID=RSU.DIRECT_MSTR_PLCY_OID --AND MPD.END_DATE='9999-12-31'
	LEFT JOIN  [EDW_PREPROD]..MAP_TRANSACTION_INSURER_EDW MTI ON RSU.TRANSACTION_INSURER_OID= MTI.BE_ID AND MTI.END_DATE='9999-12-31'
	LEFT JOIN openbox_ICP_FLAG OIF ON OIF.ssectionreference=mpd.SECT_TYPE COLLATE DATABASE_DEFAULT
	LEFT JOIN GENIUS_ICP_FLAG GIF	   ON GIF.PolicyNumber=mpd.PLCY_NBR
	OUTER APPLY EDW_PREPROD..GET_TIRS_ICP(mti.TRANSACTION_INSURER_CODE,'n/a',mpd.UW__1,COALESCE(OIF.lICPCededKey,gif.ICP) ) ICP
	WHERE rsu.accounting_period_date = @accounting_period_for_load
		AND ( rsu.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rsu.accounting_period_date, rsu.insert_datetime, @builds_count) = 1 )
		AND mti.TRANSACTION_INSURER_CODE IN ('AWLL','AWAL')
	--AND rsu.TRANSACTIONICP <> icp.lossicp

  /*------------------- New Logic for RI Min Ceded Premium */

        UPDATE  RSDU
        SET   
        --SELECT
        --RSDU.source_key, MP.PLCY_NBR, 
          TransactionICP = CASE
							WHEN (
								Transaction_Insurer_Code IN (
								'AWAU',
								'AWRE',
								'DNA',
								'DSI',
								'CIC', 'CSIC', 'PRIC', 'GAIC', 'AWSIC','AWSLIC' ,
								'NUIC'
								) AND CLM.CLM_SECT is null and mt.K1PERIOD_OF_TIME >='1/1/2018'
							) THEN 0
							WHEN Transaction_Insurer_Code = 'AWAU'
                                      THEN CASE WHEN PLCY_PROD_SECT_CD COLLATE database_default IN (
                                                     SELECT SectionCode
                                                --     FROM   EDW_STAGING.dbo.stg_cbe_productgroup
                                                     FROM   EDW_STAGING.genius.productgroup
                                                 WHERE  ( SectionName LIKE '%Lexington%' )
                                                            OR ( ProductDepartmentName LIKE '%Lexington%' ) )
                                                     AND ASSMD_DIRECT_CD = 'A'
                                                     AND ( CAST(INCEPT__1 AS DATETIME) BETWEEN '07/01/2004'
                                                              AND
                                                              '12/31/2004' )
                                                THEN 0
                                                WHEN CONVERT(DATETIME, INCEPT__1) < '01/01/2008'
                                                THEN 0.85
                                                WHEN CONVERT(DATETIME, INCEPT__1) > '12/31/2007'
                                                THEN 0.7
                                                ELSE 0
                                           END
                                      WHEN Transaction_Insurer_Code IN (
                                           'NUIC', 'AWNAC' )
                                      THEN CASE WHEN PLCY_PROD_SECT_CD COLLATE database_default IN (
                                                     SELECT SectionCode
                                                     --FROM   EDW_STAGING.dbo.stg_cbe_productgroup
                                                     FROM   EDW_STAGING.genius.productgroup
                                                     WHERE  ( SectionName LIKE '%Lexington%' )
                                                            OR ( ProductDepartmentName LIKE '%Lexington%' ) )
                                                     AND ASSMD_DIRECT_CD = 'A'
                                                     AND ( CAST(INCEPT__1 AS DATETIME) BETWEEN '07/01/2004'
                                                              AND
                                                              '12/31/2004' )
                                                THEN 0
                                                WHEN CONVERT(DATETIME, INCEPT__1) >= '12/31/2006'
                                                     AND RISK_LOC_ST_CD = 'FL'
                                                THEN 0.50
                                                WHEN CONVERT(DATETIME, INCEPT__1) < '01/01/2008'
                                                     AND RISK_LOC_ST_CD <> 'FL'
                                                THEN 0.85
                                                WHEN CONVERT(DATETIME, INCEPT__1) > '12/31/2007'
                                                     AND RISK_LOC_ST_CD <> 'FL'
                                                THEN 0.70
                                                ELSE 0
                                           END
                                      WHEN Transaction_Insurer_Code = 'AWRE'
                                      THEN CASE WHEN CONVERT(DATETIME, INCEPT__1) < '01/01/2008'
                                                     AND RISK_LOC_ST_CD <> 'FL'
                                                THEN 0.85
                                                WHEN CONVERT(DATETIME, INCEPT__1) > '02/29/2008'
                                                     AND RISK_LOC_ST_CD = 'FL'
                                                THEN 0.50
                                                WHEN CONVERT(DATETIME, INCEPT__1) > '02/29/2008'
                                                     AND RISK_LOC_ST_CD <> 'FL'
                                                THEN 0.70
                                                ELSE 0
                                           END
                                      WHEN Transaction_Insurer_Code IN ( 'CIC',
                                                              'CSIC', 'PRIC',
                                                              'GAIC' )
                                      THEN CASE WHEN CONVERT(DATETIME, INCEPT__1) < '10/20/2008'
                                                THEN 0
                                                WHEN CONVERT(DATETIME, INCEPT__1) >= '10/20/2008'
                                                     AND RISK_LOC_ST_CD = 'FL'
                                                THEN 0.50
                                                WHEN CONVERT(DATETIME, INCEPT__1) >= '10/20/2008'
                                                     AND RISK_LOC_ST_CD <> 'FL'
                                                THEN 0.70
                                                ELSE 0
                                           END
                                      WHEN Transaction_Insurer_Code IN ( 'DNA' )
                                      THEN CASE WHEN RISK_LOC_CTRY_CD = 'CANAD'
                                                THEN  -- Canada Specific ICP
                                                     CASE WHEN CONVERT(DATETIME, INCEPT__1) < '01/01/2013'
                                                          THEN 0.25
                                                          ELSE 0.70
                                                     END
                                                ELSE CASE WHEN CONVERT(DATETIME, INCEPT__1) < '10/20/2008'
                                                          THEN 0
                                                          WHEN CONVERT(DATETIME, INCEPT__1) >= '10/20/2008'
                                                              AND RISK_LOC_ST_CD = 'FL'
                                                          THEN 0.50
                                                          WHEN CONVERT(DATETIME, INCEPT__1) >= '10/20/2008'
                                                              AND RISK_LOC_ST_CD <> 'FL'
                                                          THEN 0.70
                                                          ELSE 0
                                                     END
                                           END
                                      WHEN Transaction_Insurer_Code IN ( 'DSI' )
                                      THEN CASE WHEN CONVERT(DATETIME, INCEPT__1) < '10/20/2008'
                                                THEN 0
                                                WHEN CONVERT(DATETIME, INCEPT__1) >= '10/20/2008'
                                                     AND CONVERT(DATETIME, INCEPT__1) < '01/01/2010'
                                                THEN 0.63
                                                WHEN CONVERT(DATETIME, INCEPT__1) >= '01/01/2010'
                                                THEN 0.70
                                                ELSE 0
                                           END
                                      WHEN Transaction_Insurer_Code IN (
                                           'AWAR' )
                                      THEN -- aw europe re
                                           CASE WHEN LOB_CD IN ( 'C1A',
                                                              'ENERGY', 'ENER' )
                                                     AND CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                              AND
                                                              '05/31/2006'
                                                THEN 14.0000 / 34.0000
                                                WHEN LOB_CD IN ( 'C1A',
                                                              'ENERGY', 'ENER' )
                                                     AND CAST(INCEPT__1 AS DATETIME) BETWEEN '06/01/2006'
                                                              AND
                                                              '05/31/2007'
                                                THEN 21.5000 / 41.5000
                                                WHEN LOB_CD IN ( 'C1A',
                                                              'ENERGY', 'ENER' )
                                                     AND CAST(INCEPT__1 AS DATETIME) BETWEEN '06/01/2007'
                                                              AND
                                                              '12/31/2007'
                                                THEN .80
                                                WHEN CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                              AND
                                                              '09/30/2005'
                                                THEN 35.0000 / 55.0000
                                                WHEN CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2005'
                                                              AND
                                                              '03/31/2006'
                                                THEN 45.0000 / 65.0000
                                                WHEN CAST(INCEPT__1 AS DATETIME) BETWEEN '04/01/2006'
                                                              AND
                                                              '10/31/2006'
                                                THEN 35.0000 / 55.0000
                                                WHEN CAST(INCEPT__1 AS DATETIME) < '10/01/2004'
                                                THEN 0.8500
                                                WHEN CAST(INCEPT__1 AS DATETIME) BETWEEN '10/01/2004'
                                                              AND
                                                              '12/31/2007'
                                                THEN 25.0000 / 45.0000
                                                WHEN CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                                                THEN 0.85
                                                ELSE 0
                                           END
                                      WHEN Transaction_Insurer_Code IN (
                                           'AWAE' )
                                      THEN 	 -- aw europe
                                           CASE WHEN CAST(INCEPT__1 AS DATETIME) < '1/1/2008'
                                                THEN 0.85
                                                WHEN CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                                                THEN 0.85
                                                ELSE 0
                                           END
                                      WHEN Transaction_Insurer_Code IN (
                                           'AWSP' )
                                      THEN	-- singapore
                                           CASE WHEN CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                                                THEN 0.85
                                                ELSE 0
                                           END
                                      WHEN Transaction_Insurer_Code IN (
                                           'AWSW' ) THEN 0 -- switzerland
                                      WHEN Transaction_Insurer_Code IN (
                                           'AWLB' ) THEN 0 -- labuan
                                      WHEN Transaction_Insurer_Code IN (
                                           'AWAS', 'AWLL', 'AWAL' ) THEN 0 -- hk
                                      WHEN Transaction_Insurer_Code IN (
                                           'AWAC', 'AWTC' ) THEN 1.0 -- bda, bda trade credit
                                      ELSE 0
                                 END ,
                transactionICPFLAG = CASE WHEN CAST(INCEPT__1 AS DATETIME) > '12/31/2007'
                                          THEN 'Gross'
                                          ELSE 'Net'
                                     END
        --INTO #FirstICP
        FROM    EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING RSDU
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI MP ON RSDU.CEDED_MSTR_PLCY_OID = MP.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TI ON RSDU.TRANSACTION_INSURER_OID = TI.BE_ID
                LEFT JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON RSDU.CLM_SECT_OID = CLM.CLM_SECT and CLM.end_date = '12/31/9999'
				LEFT JOIN EDW_PREPROD..MAP_TIME MT ON RSDU.REPORTING_DAY__OID = MT.BE_ID
        WHERE RSDU.accounting_period_date = @accounting_period_for_load
		AND ( RSDU.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(RSDU.accounting_period_date, RSDU.insert_datetime, @builds_count) = 1 )
        AND RSDU.source_key =16 -- MinCeded Prem
	      --AND MP.PLCY_NBR = '0304-9961/1513272'
        

  ;WITH openbox_ICP_FLAG AS (
					SELECT DISTINCT
								--p.sPolicyNo,
								p.sPolicyReference, p.nYearOfAccount,
                                PS.ssectionreference ,
                                CASE WHEN ps.lICPCededKey = 2 THEN 'Y'
                                     ELSE 'N'
                                END AS lICPCededKey
                       FROM     SRC_LLOYDS_DB.dbo.PolicySection PS
                                JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PA.lPolicyActivityKey = PS.lPolicyActivityKey
                                JOIN SRC_LLOYDS_DB.dbo.Policy P ON P.lActivePolicyActivityKey = PA.lPolicyActivityKey
						--WHERE Ps.ssectionreference='P03587F14AA'
						--WHERE p.sPolicyReference='P01474E11A'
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

update 			RSU
SET TRANSACTIONICP=icp.lossicp
--			select TRANSACTIONICP,icp.lossicp
	FROM EDW_PREPROD.[WHSUSR].RS_DIRECT_UNDERWRITING RSU (NOLOCK) 
	inner JOIN EDW_PREPROD..MAP_POLICY_RI MPD ON MPD.BE_ID=RSU.CEDED_MSTR_PLCY_OID --AND MPD.END_DATE='9999-12-31'
	LEFT JOIN  [EDW_PREPROD]..MAP_TRANSACTION_INSURER_EDW MTI ON RSU.TRANSACTION_INSURER_OID= MTI.BE_ID AND MTI.END_DATE='9999-12-31'
	LEFT JOIN openbox_ICP_FLAG OIF ON OIF.ssectionreference=mpd.SECT_TYPE COLLATE DATABASE_DEFAULT
	LEFT JOIN GENIUS_ICP_FLAG GIF	   ON GIF.PolicyNumber=mpd.PLCY_NBR
	OUTER APPLY EDW_PREPROD..GET_TIRS_ICP(mti.TRANSACTION_INSURER_CODE,'n/a',mpd.UW__1,COALESCE(OIF.lICPCededKey,gif.ICP) ) ICP
	WHERE rsu.accounting_period_date = @accounting_period_for_load -- '11/01/2021'
		AND ( rsu.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rsu.accounting_period_date, rsu.insert_datetime, @builds_count) = 1 )
		AND mti.TRANSACTION_INSURER_CODE IN ('AWLL','AWAL')
	--AND rsu.TRANSACTIONICP <> icp.lossicp
        AND rsu.source_key =16 -- everything except Dragon


    -- US ICP update, no premium icp after 1/1/2018

UPDATE rs
set TRANSACTIONICP = 0
FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
	INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRX_INSURER ON RS.TRANSACTION_INSURER_OID = TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE = '12/31/9999'
    LEFT JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON rs.CLM_SECT_OID = CLM.CLM_SECT
where rs.accounting_period_date = @accounting_period_for_load -- '12/01/2021' -- @accounting_period_for_load
	AND ( rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
	and TRX_INSURER.TRANSACTION_INSURER_CODE in ('AWAU','AWRE','DNA','DSI','CIC','CSIC','PRIC','GAIC','AWSIC','AWSLIC','NUIC','VCVCR','VCVES','VCVRE','VCVRM','VSIC')
	and rs.TRANSACTIONICP <> 0
	and CLM.CLM_SECT is null
    AND rs.source_key =16 -- MinimumCededPrem


UPDATE rs
set TRANSACTIONICP = 0
FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
    INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI pol on rs.CEDED_MSTR_PLCY_OID = pol.BE_ID
    INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRX_INSURER ON RS.TRANSACTION_INSURER_OID = TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE = '12/31/9999'
    INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON rs.CLM_SECT_OID = CLM.CLM_SECT
where rs.accounting_period_date = @accounting_period_for_load -- '12/01/2021' -- @accounting_period_for_load
	AND ( rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
	--AND rs.accounting_period_date >= '1/1/2018'
	and TRX_INSURER.TRANSACTION_INSURER_CODE in ('AWAU','AWRE','DNA','DSI','CIC','CSIC','PRIC','GAIC','AWSIC','AWSLIC','NUIC','VCVCR','VCVES','VCVRE','VCVRM','VSIC')
	and year(pol.[INCEPT__1]) >= 2018
    AND rs.source_key =16 -- MinmumCededPrem


UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
SET     TRANSACTIONICP = '0' --'0.85'
FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
        INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW ins ON ins.BE_ID = rs.TRANSACTION_INSURER_OID
WHERE   rs.accounting_period_date = @accounting_period_for_load -- '12/01/2021'  --@accounting_period_for_load
		AND ( rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
		AND ins.TRANSACTION_INSURER_CODE = 'AWSP'
        AND ( TRANSACTIONICP IS  NULL
                OR TRANSACTIONICP != '0'
            )
    --AND rs.accounting_period_date >= '10/01/2021' 
    

UPDATE  EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
SET     TRANSACTIONICP = '0'
FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
        INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW ins ON ins.BE_ID = rs.TRANSACTION_INSURER_OID
WHERE rs.accounting_period_date = @accounting_period_for_load -- '12/01/2021' --@accounting_period_for_load
	AND ( rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
	AND ins.TRANSACTION_INSURER_CODE = 'AWAS'

  /*---------------------------------New Logic End Min Ceded Premium- Pavan   */

  -- US ICP update, no premium icp after 1/1/2018

UPDATE rs
set TRANSACTIONICP = 0
FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
	INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRX_INSURER ON RS.TRANSACTION_INSURER_OID = TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE = '12/31/9999'
    LEFT JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON rs.CLM_SECT_OID = CLM.CLM_SECT
where rs.accounting_period_date = @accounting_period_for_load
	AND ( rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
	and TRX_INSURER.TRANSACTION_INSURER_CODE in ('AWAU','AWRE','DNA','DSI','CIC','CSIC','PRIC','GAIC','AWSIC','AWSLIC','NUIC','VCVCR','VCVES','VCVRE','VCVRM','VSIC')
	and rs.TRANSACTIONICP <> 0
	and CLM.CLM_SECT is null

UPDATE rs
set TRANSACTIONICP = 0
FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
    INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol on rs.DIRECT_MSTR_PLCY_OID = pol.BE_ID
    INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRX_INSURER ON RS.TRANSACTION_INSURER_OID = TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE = '12/31/9999'
    INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON rs.CLM_SECT_OID = CLM.CLM_SECT
where rs.accounting_period_date = @accounting_period_for_load
	AND ( rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
	and TRX_INSURER.TRANSACTION_INSURER_CODE in ('AWAU','AWRE','DNA','DSI','CIC','CSIC','PRIC','GAIC','AWSIC','AWSLIC','NUIC','VCVCR','VCVES','VCVRE','VCVRM','VSIC')
	and year(pol.[INCEPT__1]) >= 2018

--EDW-5457 mprove Post Build ICP Updates
DECLARE @DIRECT_MSTR_PLCY_OID VARCHAR(30),
        @CLM_SECT_OID varchar(30),
        @MSTR_PLCY_CD varchar(255)
 
DECLARE rsRSC CURSOR
FOR
    select distinct rs.DIRECT_MSTR_PLCY_OID,rs.CLM_SECT_OID,ATT_PLCY.MSTR_PLCY_CD
    FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol on rs.DIRECT_MSTR_PLCY_OID = pol.BE_ID
        INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON POL.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999'
        INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRX_INSURER ON RS.TRANSACTION_INSURER_OID = TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE = '12/31/9999'
        INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON rs.CLM_SECT_OID = CLM.CLM_SECT
    where rs.accounting_period_date = @accounting_period_for_load
	AND ( rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
    and TRX_INSURER.TRANSACTION_INSURER_CODE in ('AWAU','AWRE','DNA','DSI','CIC','CSIC','PRIC','GAIC','AWSIC','AWSLIC','NUIC','VCVCR','VCVES','VCVRE','VCVRM','VSIC')
    and year(pol.[INCEPT__1]) = 2017

OPEN rsRSC  
FETCH NEXT FROM rsRSC INTO @DIRECT_MSTR_PLCY_OID, @CLM_SECT_OID, @MSTR_PLCY_CD

WHILE @@FETCH_STATUS = 0 
    BEGIN        
        UPDATE rs
        set TRANSACTIONICP = 0
        FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
        WHERE rs.accounting_period_date = @accounting_period_for_load
		AND ( rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
		AND rs.DIRECT_MSTR_PLCY_OID = @DIRECT_MSTR_PLCY_OID
        and rs.CLM_SECT_OID = @CLM_SECT_OID
        and (select  max(rs1.transactionicp)
                                FROM  EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs1
                                    INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol1 on rs1.DIRECT_MSTR_PLCY_OID = pol1.BE_ID
                                    INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY1 ON POL1.MSTR_PLCY_CD = ATT_PLCY1.MSTR_PLCY_CD AND ATT_PLCY1.END_DATE = '12/31/9999'
                                    LEFT JOIN EDW_PREPROD.dbo.MAP_CLM_EDW CLM1 ON rs1.CLM_SECT_OID = CLM1.CLM_SECT
                                WHERE ATT_PLCY1.MSTR_PLCY_CD = @MSTR_PLCY_CD and CLM1.CLM_SECT is null
                                ) = 0
        FETCH NEXT FROM rsRSC INTO @DIRECT_MSTR_PLCY_OID, @CLM_SECT_OID, @MSTR_PLCY_CD
    END
CLOSE rsRSC
DEALLOCATE rsRSC
--

/* Below statements are used update ICP of Bespoke policies to 0 expect EUC ('PROGRAMMES','AFFINITY') */
UPDATE	rs
SET		[TRANSACTIONICP] = 0
FROM	     [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] rs
JOIN	     EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol on rs.DIRECT_MSTR_PLCY_OID = pol.BE_ID
WHERE     [TXN_PROD_DEPT_NM] = 'Bespoke'
AND       rs.L03 = 'CCL0101'
AND       rs.MBU IN ('LYC')
AND       rs.accounting_period_date = @accounting_period_for_load
AND ( rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )

UPDATE	rs
SET		[TRANSACTIONICP] = 0
FROM	     [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] rs
JOIN	     EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol on rs.DIRECT_MSTR_PLCY_OID = pol.BE_ID
WHERE     [TXN_PROD_DEPT_NM] = 'Bespoke'
AND       rs.L03 = 'CCL0101'
AND       rs.MBU IN ('EUC')
AND       pol.PLCY_PROD_SECT_NAME NOT IN ('PROGRAMMES','AFFINITY')
AND       rs.accounting_period_date = @accounting_period_for_load
AND ( rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )

UPDATE	rs
SET		[TRANSACTIONICP] = 0
FROM	[EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] rs
WHERE	rs.accounting_period_date = @accounting_period_for_load
AND ( rs.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rs.accounting_period_date, rs.insert_datetime, @builds_count) = 1 )
AND [TXN_PROD_DEPT_NM] = 'Cyber'
AND	L01 IN('LSL', 'LSS') and L03 = 'CPL0302'

    --END of code migrated from proc EDW_PREPROD.dbo.usp_post_build_rs_direct_underwriting

 /* Below statement are used to update ICP for Lloyds ES */

UPDATE	rs
SET		[TRANSACTIONICP] = CASE WHEN BRANCH_CD IN ('LESL','LESB','LLYBDA') THEN 0.30 ELSE 0 END
FROM	[EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] rs
INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK) ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
WHERE	TXN_PROD_DEPT_CD = 'C2CY' AND [TXN_PROD_DEPT_NM] = 'Cyber'
AND		L01 IN('LSL', 'LSS') and L03 = 'CPL0302'
AND rs.accounting_period_date = @accounting_period_for_load

/*End */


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

