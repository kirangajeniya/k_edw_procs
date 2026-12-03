-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Transaction_Icp


CREATE PROCEDURE SSIS.[usp_STG_Transaction_Icp]
AS /*****************************************************************************
	**		Name:	[SSIS].[usp_STG_Transaction_Icp]
	**		Desc:	add description here
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		10/20/2011	Gray Eastaugh	Initial Version
	**		05/01/2013	Gray Eastaugh	Change to AWAR incept date query to include 2008-01-01 in 0.85 ICP calc
	**		12/18/2013	Tom Quinn		Changed for DNA / Canada
	**		02/20/2015	Tom Quinn		AWAL logic
	**		10/22/2015	Gray Eastaugh	Update to AWAR logic to resolve issues with policies that cross AWAR/AWAE/AWAC
	**		01/16/2018  Max Gluzman	    update US ICP logic to 0 for any transaction regardless of YOA 2018 or later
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
			
         UPDATE  tds
        SET     TransactionICP = CASE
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
                                                     FROM   EDW_STAGING.dbo.stg_cbe_productgroup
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
                                                     FROM   EDW_STAGING.dbo.stg_cbe_productgroup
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
        FROM    EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MASTER_POLICY = MP.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER TI ON TDS.TRANSACTION_INSURER = TI.BE_ID
                LEFT JOIN EDW_PREPROD.dbo.MAP_CLM CLM ON TDS.CLAIM_SECTION = CLM.CLM_SECT and CLM.end_date = '12/31/9999'
				LEFT JOIN EDW_PREPROD..MAP_TIME MT ON TDS.REPORTING_DAY=MT.BE_ID
	


/*
			-- New addition as per Marshall for AWAR and incept dates between 10/1/2004 and 12/31/2007 (inclusive)
			-- ICP is based on % of premium ceded by policy so it can't be done at the transaction level as per above ICP derivation
			-- Updated to only update the policies that are related to AWAR on the transaction insured code
        UPDATE  EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING
        SET     TransactionICP = Final_ICP.TransactionICP
        FROM    EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MASTER_POLICY = MP.BE_ID
				INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER INS ON TDS.TRANSACTION_INSURER=INS.BE_ID AND INS.END_DATE='9999-12-31'
                INNER JOIN ( SELECT plcy_nbr ,
                                    incept__1 ,
                                    PremUSD ,
                                    CededPremUSD ,
                                    ROUND(CASE WHEN ABS(PremUSD + CededPremUSD) <= 1
                                               THEN 0
                                               ELSE CASE WHEN ( 0.8 * PremUSD
                                                              + 1
                                                              * CededPremUSD )
                                                              / ( PremUSD
                                                              + CededPremUSD ) < 0
                                                         THEN 0
                                                         ELSE ( 0.8 * PremUSD
                                                              + 1
                                                              * CededPremUSD )
                                                              / ( PremUSD
                                                              + CededPremUSD )
                                                    END
                                          END, 2) AS TransactionICP
                             FROM   ( SELECT    plcy_nbr ,
                                                incept__1 ,
                                                SUM(CASE WHEN PRMFLG.PREM_FLG_NAME = 'Y'
                                                              AND RIFLAG.GROSS_RI_NAME = 'Gross'
                                                         THEN TDS.TRANSACTION_AMOUNT__USD_
                                                         ELSE 0
                                                    END) AS PremUSD ,
                                                SUM(CASE WHEN PRMFLG.PREM_FLG_NAME = 'Y'
                                                              AND RIFLAG.GROSS_RI_NAME = 'RI'
                                                         THEN TDS.TRANSACTION_AMOUNT__USD_
                                                         ELSE 0
                                                    END) AS CededPremUSD
                                      FROM      EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS
                                                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MASTER_POLICY = MP.BE_ID
                                                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER TI ON TDS.TRANSACTION_INSURER = TI.BE_ID
                                                INNER JOIN EDW_PREPROD.dbo.MAP_GROSS_RI RIFLAG ON TDS.GROSS_RI = RIFLAG.BE_ID
                                                              AND RIFLAG.END_DATE = '12/31/9999'
                                                INNER JOIN EDW_PREPROD.dbo.MAP_PREMIUM_FLAG PRMFLG ON TDS.PREMIUM_FLAG = PRMFLG.BE_ID
                                                              AND PRMFLG.END_DATE = '12/31/9999'
                                      WHERE     TI.TRANSACTION_INSURER_CODE = 'AWAR'
                                                AND MP.INCEPT__1 BETWEEN '10/1/2004' AND '12/31/2007'
                                      GROUP BY  plcy_nbr ,
                                                MP.INCEPT__1
                                    ) T1
                           ) Final_ICP ON MP.PLCY_NBR = Final_ICP.PLCY_NBR
				WHERE
					INS.TRANSACTION_INSURER_CODE='AWAR'
*/


			-- special cases
        UPDATE  EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING
        SET     TransactionICP = ICPValue
        FROM    EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING TDS
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP ON TDS.DIRECT_MASTER_POLICY COLLATE database_default = MP.BE_ID
                INNER JOIN EDW_STAGING.dbo.STG_Policy_ICP_SpecialCases SC ON MP.PLCY_NBR COLLATE database_default = SC.PolicyReferenceID


						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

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
                ROLLBACK TRANSACTION;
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

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

