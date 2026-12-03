-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_Load_Lookup_SuretyReport_Tables


CREATE PROCEDURE dbo.usp_Load_Lookup_SuretyReport_Tables
AS 

	/*****************************************************************************
	**		Name:	SP.  EDW_PREPROD.dbo.usp_Load_Lookup_SuretyReport_Tables

	**		Desc:	Create Quarterly Surety Reports
	**		Tables:  
	**			 EDW_PREPROD.dbo.LOOKUP_DRAGON_SURETY_POLICY
	**			 EDW_PREPROD.WHSUSR.RS_Direct_Underwriting 
	**			 EDW_PREPROD.dbo.vw_MAP_POLICY_DIRECT_EDW 
	**			 EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW 
	**			 EDW_PREPROD.dbo.ATT_COV_EDW 
	**			 EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER MAP_TXN_INSURER
	**			 EDW_PREPROD.dbo.MAP_TIME MAP_TIME_ACCOUNTINGPERIOD
	**	 		
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		12/16/2016	Edwin Ignaci		initial version

	********************************************************************************************************************************/

    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 
	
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
        @vs_object_name VARCHAR(50) ,
        @vdtCloseDate DATETIME , 
        @vsAccountingPeriod VARCHAR(10) ,
        @vn_WrittenQuarterlySuretyTable_max_period VARCHAR(10) ,
		@vn_OutstandingQuarterlySuretyTable_max_period VARCHAR(10) ,

        @vdtProcessFromDate AS DATETIME ,
        @vdtProcessToDate AS DATETIME

    SET @vn_error  =  0
    SET @vs_process_name  =  OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed  =  0
    SET @vdt_process_start_datetime  =  CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
					
		/***********************************
		Get current data date
		************************************/
		SELECT @vdt_data_datetime  =  (SELECT sql_date FROM etl.dbo.DAY WHERE today  =  1)

		/***********************************************************
		Get CloseDate and accounting period info for date prior to todays date
		************************************************************/

		SELECT top 1 @vdtCloseDate = Closedate, @vsAccountingPeriod = ReportingMonth
		FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END
		where CloseDate < (SELECT sql_date FROM etl.dbo.DAY WHERE today  =  1)
		order by CloseDate desc
 
  		/******************************************************************************************************************
		Determine if Written Quarterly Surety table have already been processed for the retrieved accounting period, if so do not run
		*******************************************************************************************************************/

		SELECT @vn_WrittenQuarterlySuretyTable_max_period = MAX(AS_OF_PERIOD)
		FROM EDW_PREPROD.dbo.LOOKUP_WRITTEN_QUARTERLY_SURETY

		IF @vn_WrittenQuarterlySuretyTable_max_period >= @vsAccountingPeriod
		BEGIN
			SET @vs_user_message = 'Quarterly Surety Report tables for ' + @vsAccountingPeriod + ' have already been loaded'
			GOTO ENDPROC----do not run the proc
		END

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_WRITTEN_QUARTERLY_SURETY
		   (AS_OF_PERIOD
		   ,BOND_NUMBER
		   ,EFFECTIVE_DATE
		   ,EXPIRATION_DATE
		   ,BOND_STATUS
		   ,SFAA_CLASS_CODE
		   ,SFAA_CODE
		   ,BOND_AMOUNT
		   ,PREMIUM
		   ,FEDERAL_OBLIGATION
		   ,ISSUING_COMPANY
		   ,LOCATION
		   ,PROJECT_STATE
		   ,POLICY_NUMBER
		   ,ACCOUNTING_PERIOD_DATE
		   ,TYPE_OF_BOND
		   ,QUARTER
		   ,TOTAL_BOND_AMOUNT
		   ,TOTAL_PREMIUM
		   ,MONTH19)
		SELECT  @vsAccountingPeriod ,
				"T0"."C0" ,
				"T0"."C1" ,
				"T0"."C2" ,
				"T0"."C3" ,
				"T0"."C4" ,
				"T0"."C5" ,
				"T0"."C6" ,
				"T0"."C7" ,
				"T0"."C8" ,
				"T0"."C9" ,
				"T0"."C10" ,
				"T0"."C11" ,
				"T0"."C12" ,
				"T0"."C13" ,
				"T0"."C14" ,
				"T0"."C15" ,
				"T0"."C6"  ,
				"T0"."C16" ,
				"T0"."C17"
				FROM    ( SELECT    "Written_Policy"."BOND_NUMBER" AS "C0" ,
									"Written_Policy"."EFFECTIVE_DATE" AS "C1" ,
									"Written_Policy"."EXPIRATION_DATE" AS "C2" ,
									"Written_Policy"."BOND_STATUS" AS "C3" ,
									LTRIM(RTRIM("Written_Policy"."SFAA_CLASS_CODE")) AS "C4" ,
									"Written_Policy"."SFAA_CODE" AS "C5" ,
									SUM("Written_Policy"."BOND_AMOUNT") AS "C6" ,
									"Written_Policy"."PREMIUM" AS "C7" ,
									"Written_Policy"."FEDERAL_OBLIGATION" AS "C8" ,
									"Written_Policy"."ISSUING_COMPANY" AS "C9" ,
									"Written_Policy"."LOCATION" AS "C10" ,
									"Written_Policy"."PROJECT_STATE" AS "C11" ,
									"Direct_UnderWriting"."Policy_Number" AS "C12" ,
									"Direct_UnderWriting"."Accounting_Period_Date" AS "C13" ,
									"Written_Policy"."TYPE_OF_BOND" AS "C14" ,
									(CASE WHEN SUBSTRING("Direct_UnderWriting"."Accounting_Period_Date",
														6, 2) BETWEEN '01'
															  AND     '03'
										 THEN 'Through the end of 1st Quarter:'
										 WHEN SUBSTRING("Direct_UnderWriting"."Accounting_Period_Date",
														6, 2) BETWEEN '04'
															  AND     '06'
										 THEN 'Through the end of 2nd Quarter:'
										 WHEN SUBSTRING("Direct_UnderWriting"."Accounting_Period_Date",
														6, 2) BETWEEN '07'
															  AND     '09'
										 THEN 'Through the end of 3rd Quarter:'
										 WHEN SUBSTRING("Direct_UnderWriting"."Accounting_Period_Date",
														6, 2) BETWEEN '10'
															  AND     '12'
										 THEN 'Through the end of 4th Quarter:'
									END) AS "C15" ,
									MIN("Written_Policy"."PREMIUM") AS "C16" ,

									SUBSTRING("Direct_UnderWriting"."Accounting_Period_Date", 6, 2) AS "C17"

						  FROM      ( SELECT    "T0"."C0" AS "BOND_NUMBER" ,
												"T0"."C1" AS "EFFECTIVE_DATE" ,
												"T0"."C2" AS "EXPIRATION_DATE" ,
												"T0"."C3" AS "SFAA_CLASS_CODE" ,
												"T0"."C4" AS "SFAA_CODE" ,
												"T0"."C5" AS "BOND_AMOUNT" ,
												"T0"."C6" AS "PREMIUM" ,
												"T0"."C7" AS "BOND_STATUS" ,
												"T0"."C8" AS "FEDERAL_OBLIGATION" ,
												"T0"."C9" AS "ISSUING_COMPANY" ,
												"T0"."C10" AS "LOCATION" ,
												"T0"."C11" AS "PROJECT_STATE" ,
												"T0"."C12" AS "TYPE_OF_BOND" ,
												"T0"."C13" AS "CLOSED_DATE"

									  FROM      ( SELECT    "LOOKUP_DRAGON_SURETY_POLICY"."BOND_NUMBER" AS "C0" ,
															CAST("LOOKUP_DRAGON_SURETY_POLICY"."EFFECTIVE_DATE" AS DATE) AS "C1" ,
															CAST("LOOKUP_DRAGON_SURETY_POLICY"."EXPIRATION_DATE" AS DATE) AS "C2" ,
															'*'
															+ SUBSTRING("LOOKUP_DRAGON_SURETY_POLICY"."SFAA_CLASS_CODE",
																		6, 100) AS "C3" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."SFAA_CODE" AS "C4" ,
															SUM("LOOKUP_DRAGON_SURETY_POLICY"."BOND_AMOUNT") AS "C5" ,
															SUM("LOOKUP_DRAGON_SURETY_POLICY"."PREMIUM") AS "C6" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."BOND_STATUS" AS "C7" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."FEDERAL_OBLIGATION" AS "C8" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."ISSUING_COMPANY" AS "C9" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."LOCATION" AS "C10" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."PROJECT_STATE" AS "C11" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."TYPE_OF_BOND" AS "C12" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."CLOSED_DATE"  AS "C13"
												  FROM      "EDW_PREPROD"."dbo"."LOOKUP_DRAGON_SURETY_POLICY" "LOOKUP_DRAGON_SURETY_POLICY"
												  GROUP BY  "LOOKUP_DRAGON_SURETY_POLICY"."BOND_NUMBER" ,
															CAST("LOOKUP_DRAGON_SURETY_POLICY"."EFFECTIVE_DATE" AS DATE) ,
															CAST("LOOKUP_DRAGON_SURETY_POLICY"."EXPIRATION_DATE" AS DATE) ,
															'*'
															+ SUBSTRING("LOOKUP_DRAGON_SURETY_POLICY"."SFAA_CLASS_CODE",
																		6, 100) ,
															"LOOKUP_DRAGON_SURETY_POLICY"."SFAA_CODE" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."BOND_STATUS" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."FEDERAL_OBLIGATION" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."ISSUING_COMPANY" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."LOCATION" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."PROJECT_STATE" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."TYPE_OF_BOND" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."CLOSED_DATE"
												  HAVING    SUM("LOOKUP_DRAGON_SURETY_POLICY"."BOND_AMOUNT") <> 0

												) "T0"

									) "Written_Policy" ,

									( SELECT    SUM("RS_Direct_Underwriting"."PREMIUMUSD") AS "Earned_Premium__USD_" ,
												SUBSTRING("coguda10"."PLCY_NBR", 1, 9) AS "Policy_Number" ,
												"MAP_TXN_INSURER"."TRANSACTION_INSURER_NAME" AS "Transaction_Insurer_Name" ,
												CAST(REPLACE("MAP_TIME_ACCOUNTINGPERIOD"."MONTH_CODE", 'M', '/') AS VARCHAR(7)) AS "Accounting_Period_Date"

									  FROM      "EDW_PREPROD"."WHSUSR"."RS_Direct_Underwriting" "RS_Direct_Underwriting" ,
												"EDW_PREPROD"."dbo"."vw_MAP_POLICY_DIRECT_EDW" "coguda10" ,
												"EDW_PREPROD"."dbo"."ATT_PLCY_SECT_DET_EDW" "coguda11" ,
												"EDW_PREPROD"."dbo"."ATT_COV_EDW" "coguda12" ,
												"EDW_PREPROD"."dbo"."MAP_TRANSACTION_INSURER" "MAP_TXN_INSURER" ,
												"EDW_PREPROD"."dbo"."MAP_TIME" "MAP_TIME_ACCOUNTINGPERIOD"
									  WHERE     "RS_Direct_Underwriting"."ACCOUNTING_PERIOD_MONTH__" = "MAP_TIME_ACCOUNTINGPERIOD"."BE_ID"
												AND "MAP_TXN_INSURER"."BE_ID" = "RS_Direct_Underwriting"."TRANSACTION_INSURER_OID"
												AND "coguda10"."BE_ID" = "RS_Direct_Underwriting"."DIRECT_MSTR_PLCY_OID"
												AND "MAP_TIME_ACCOUNTINGPERIOD"."MONTH_" <> '$NOOID'
												AND "MAP_TIME_ACCOUNTINGPERIOD"."DAY_" = '$NOOID'
												AND REPLACE("MAP_TIME_ACCOUNTINGPERIOD"."MONTH_CODE",
															'M', '/') > '2001/11'
												AND "MAP_TXN_INSURER"."START_DATE" <= GETDATE()
												AND "MAP_TXN_INSURER"."END_DATE" > GETDATE()
												AND "coguda10"."PLCY_SECT_DET" = "coguda11"."BE_ID"
												AND "coguda10"."COV" = "coguda12"."BE_ID"
									  GROUP BY  SUBSTRING("coguda10"."PLCY_NBR", 1, 9) ,
												"MAP_TXN_INSURER"."TRANSACTION_INSURER_NAME" ,
												CAST(REPLACE("MAP_TIME_ACCOUNTINGPERIOD"."MONTH_CODE",
															 'M', '/') AS VARCHAR(7))
									) "Direct_UnderWriting"

						  WHERE     ( "Written_Policy"."SFAA_CODE" BETWEEN 600 AND 699
									  OR "Written_Policy"."TYPE_OF_BOND" = 'Commercial'
									  AND "Written_Policy"."FEDERAL_OBLIGATION" = 'Yes'
									)

									AND "Written_Policy"."BOND_NUMBER" = "Direct_UnderWriting"."Policy_Number"

						  GROUP BY  "Written_Policy"."BOND_NUMBER" ,
									"Written_Policy"."EFFECTIVE_DATE" ,
									"Written_Policy"."EXPIRATION_DATE" ,
									"Written_Policy"."BOND_STATUS" ,
									LTRIM(RTRIM("Written_Policy"."SFAA_CLASS_CODE")) ,
									"Written_Policy"."SFAA_CODE" ,
									"Written_Policy"."PREMIUM" ,
									"Written_Policy"."FEDERAL_OBLIGATION" ,
									"Written_Policy"."ISSUING_COMPANY" ,
									"Written_Policy"."LOCATION" ,
									"Written_Policy"."PROJECT_STATE" ,
									"Direct_UnderWriting"."Policy_Number" ,
									"Direct_UnderWriting"."Accounting_Period_Date" ,
									"Written_Policy"."TYPE_OF_BOND" ,
									CASE WHEN SUBSTRING("Direct_UnderWriting"."Accounting_Period_Date",
														6, 2) BETWEEN '01'
															  AND     '03'
										 THEN 'Through the end of 1st Quarter:'
										 WHEN SUBSTRING("Direct_UnderWriting"."Accounting_Period_Date",
														6, 2) BETWEEN '04'
															  AND     '06'
										 THEN 'Through the end of 2nd Quarter:'
										 WHEN SUBSTRING("Direct_UnderWriting"."Accounting_Period_Date",
														6, 2) BETWEEN '07'
															  AND     '09'
										 THEN 'Through the end of 3rd Quarter:'
										 WHEN SUBSTRING("Direct_UnderWriting"."Accounting_Period_Date",
														6, 2) BETWEEN '10'
															  AND     '12'
										 THEN 'Through the end of 4th Quarter:'
									END ,
									SUBSTRING("Direct_UnderWriting"."Accounting_Period_Date", 6, 2)
						) "T0"

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_OUTSTANDING_QUARTERLY_SURETY
		    (AS_OF_PERIOD
			,BOND_NUMBER
			,EFFECTIVE_DATE
			,EXPIRATION_DATE
			,BOND_STATUS
			,SFAA_CLASS_CODE
			,SFAA_CODE
			,BOND_AMOUNT
			,PREMIUM
			,FEDERAL_OBLIGATION
			,ISSUING_COMPANY
			,LOCATION
			,PROJECT_STATE
			,POLICY_NUMBER
			,ACCOUNTING_PERIOD_DATE
			,TYPE_OF_BOND
			,CLOSED_DATE
			,TOTAL_PREMIUM
			,TOTAL_BOND_AMOUNT
			,MONTH19)
		SELECT  @vsAccountingPeriod ,
			"T0"."C0" ,
			"T0"."C1" ,
			"T0"."C2" ,
			"T0"."C3" ,
			"T0"."C4" ,
			"T0"."C5" ,
			"T0"."C6" ,
			"T0"."C7" ,
			"T0"."C8" ,
			"T0"."C9" ,
			"T0"."C10" ,
			"T0"."C11" ,
			"T0"."C12" ,
			"T0"."C13" ,
			"T0"."C14" ,
			"T0"."C15" ,
			"T0"."C16" ,
			"T0"."C6" ,
			"T0"."C17"
				FROM    ( SELECT    "Written_Policy"."BOND_NUMBER" AS "C0" ,
									"Written_Policy"."EFFECTIVE_DATE" AS "C1" ,
									"Written_Policy"."EXPIRATION_DATE" AS "C2" ,
									"Written_Policy"."BOND_STATUS" AS "C3" ,
									'*' + SUBSTRING("Written_Policy"."SFAA_CLASS_CODE", 6, 100) AS "C4" ,
									"Written_Policy"."SFAA_CODE" AS "C5" ,
									SUM("Written_Policy"."BOND_AMOUNT") AS "C6" ,
									"Written_Policy"."PREMIUM" AS "C7" ,
									"Written_Policy"."FEDERAL_OBLIGATION" AS "C8" ,
									"Written_Policy"."ISSUING_COMPANY" AS "C9" ,
									"Written_Policy"."LOCATION" AS "C10" ,
									"Written_Policy"."PROJECT_STATE" AS "C11" ,
									"Direct_UnderWriting"."Policy_Number" AS "C12" ,
									"Direct_UnderWriting"."Accounting_Period_Date" AS "C13" ,
									"Written_Policy"."TYPE_OF_BOND" AS "C14" ,
									"Written_Policy"."CLOSED_DATE" AS "C15" ,
									MIN("Written_Policy"."PREMIUM") AS "C16" ,
									SUBSTRING("Direct_UnderWriting"."Accounting_Period_Date", 6, 2) AS "C17"
							FROM      ( SELECT    "T0"."C0" AS "BOND_NUMBER" ,
												"T0"."C1" AS "EFFECTIVE_DATE" ,
												"T0"."C2" AS "EXPIRATION_DATE" ,
												"T0"."C3" AS "SFAA_CLASS_CODE" ,
												"T0"."C4" AS "SFAA_CODE" ,
												"T0"."C5" AS "BOND_AMOUNT" ,
												"T0"."C6" AS "PREMIUM" ,
												"T0"."C7" AS "BOND_STATUS" ,
												"T0"."C8" AS "FEDERAL_OBLIGATION" ,
												"T0"."C9" AS "ISSUING_COMPANY" ,
												"T0"."C10" AS "LOCATION" ,
												"T0"."C11" AS "PROJECT_STATE" ,
												"T0"."C12" AS "TYPE_OF_BOND" ,
												"T0"."C13" AS "CLOSED_DATE"
										FROM      ( SELECT    "LOOKUP_DRAGON_SURETY_POLICY"."BOND_NUMBER" AS "C0" ,
															CAST("LOOKUP_DRAGON_SURETY_POLICY"."EFFECTIVE_DATE" AS DATE) AS "C1" ,
															CAST("LOOKUP_DRAGON_SURETY_POLICY"."EXPIRATION_DATE" AS DATE) AS "C2" ,
															'*'
															+ SUBSTRING("LOOKUP_DRAGON_SURETY_POLICY"."SFAA_CLASS_CODE",
																		6, 100) AS "C3" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."SFAA_CODE" AS "C4" ,
															SUM("LOOKUP_DRAGON_SURETY_POLICY"."BOND_AMOUNT") AS "C5" ,
															SUM("LOOKUP_DRAGON_SURETY_POLICY"."PREMIUM") AS "C6" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."BOND_STATUS" AS "C7" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."FEDERAL_OBLIGATION" AS "C8" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."ISSUING_COMPANY" AS "C9" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."LOCATION" AS "C10" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."PROJECT_STATE" AS "C11" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."TYPE_OF_BOND" AS "C12" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."CLOSED_DATE" AS "C13"
													FROM      "EDW_PREPROD"."dbo"."LOOKUP_DRAGON_SURETY_POLICY" "LOOKUP_DRAGON_SURETY_POLICY"
													GROUP BY  "LOOKUP_DRAGON_SURETY_POLICY"."BOND_NUMBER" ,
															CAST("LOOKUP_DRAGON_SURETY_POLICY"."EFFECTIVE_DATE" AS DATE) ,
															CAST("LOOKUP_DRAGON_SURETY_POLICY"."EXPIRATION_DATE" AS DATE) ,
															'*'
															+ SUBSTRING("LOOKUP_DRAGON_SURETY_POLICY"."SFAA_CLASS_CODE",
																		6, 100) ,
															"LOOKUP_DRAGON_SURETY_POLICY"."SFAA_CODE" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."BOND_STATUS" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."FEDERAL_OBLIGATION" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."ISSUING_COMPANY" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."LOCATION" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."PROJECT_STATE" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."TYPE_OF_BOND" ,
															"LOOKUP_DRAGON_SURETY_POLICY"."CLOSED_DATE"
													HAVING    SUM("LOOKUP_DRAGON_SURETY_POLICY"."BOND_AMOUNT") <> 0
												) "T0"
									) "Written_Policy" ,
									( SELECT    SUM("RS_Direct_Underwriting"."PREMIUMUSD") AS "Earned_Premium__USD_" ,
												SUBSTRING("coguda10"."PLCY_NBR", 1, 9) AS "Policy_Number" ,
												"MAP_TXN_INSURER"."TRANSACTION_INSURER_NAME" AS "Transaction_Insurer_Name" ,
												CAST(REPLACE("MAP_TIME_ACCOUNTINGPERIOD"."MONTH_CODE",
																'M', '/') AS VARCHAR(7)) AS "Accounting_Period_Date"
										FROM      "EDW_PREPROD"."WHSUSR"."RS_Direct_Underwriting" "RS_Direct_Underwriting" ,
												"EDW_PREPROD"."dbo"."vw_MAP_POLICY_DIRECT_EDW" "coguda10" ,
												"EDW_PREPROD"."dbo"."ATT_PLCY_SECT_DET_EDW" "coguda11" ,
												"EDW_PREPROD"."dbo"."ATT_COV_EDW" "coguda12" ,
												"EDW_PREPROD"."dbo"."MAP_TRANSACTION_INSURER" "MAP_TXN_INSURER" ,
												"EDW_PREPROD"."dbo"."MAP_TIME" "MAP_TIME_ACCOUNTINGPERIOD"
										WHERE     "RS_Direct_Underwriting"."ACCOUNTING_PERIOD_MONTH__" = "MAP_TIME_ACCOUNTINGPERIOD"."BE_ID"
												AND "MAP_TXN_INSURER"."BE_ID" = "RS_Direct_Underwriting"."TRANSACTION_INSURER_OID"
												AND "coguda10"."BE_ID" = "RS_Direct_Underwriting"."DIRECT_MSTR_PLCY_OID"
												AND "MAP_TIME_ACCOUNTINGPERIOD"."MONTH_" <> '$NOOID'
												AND "MAP_TIME_ACCOUNTINGPERIOD"."DAY_" = '$NOOID'
												AND REPLACE("MAP_TIME_ACCOUNTINGPERIOD"."MONTH_CODE",
															'M', '/') > '2001/11'
												AND "MAP_TXN_INSURER"."START_DATE" <= GETDATE()
												AND "MAP_TXN_INSURER"."END_DATE" > GETDATE()
												AND "coguda10"."PLCY_SECT_DET" = "coguda11"."BE_ID"
												AND "coguda10"."COV" = "coguda12"."BE_ID"
										GROUP BY  SUBSTRING("coguda10"."PLCY_NBR", 1, 9) ,
												"MAP_TXN_INSURER"."TRANSACTION_INSURER_NAME" ,
												CAST(REPLACE("MAP_TIME_ACCOUNTINGPERIOD"."MONTH_CODE",
																'M', '/') AS VARCHAR(7))
									) "Direct_UnderWriting"
							WHERE     ( "Written_Policy"."SFAA_CODE" BETWEEN 600 AND 699
										OR "Written_Policy"."TYPE_OF_BOND" = 'Commercial'
										AND "Written_Policy"."FEDERAL_OBLIGATION" = 'Yes'
									)
									AND "Written_Policy"."CLOSED_DATE" IS NULL
									AND "Written_Policy"."BOND_NUMBER" = "Direct_UnderWriting"."Policy_Number"
							GROUP BY  "Written_Policy"."BOND_NUMBER" ,
									"Written_Policy"."EFFECTIVE_DATE" ,
									"Written_Policy"."EXPIRATION_DATE" ,
									"Written_Policy"."BOND_STATUS" ,
									'*' + SUBSTRING("Written_Policy"."SFAA_CLASS_CODE", 6, 100) ,
									"Written_Policy"."SFAA_CODE" ,
									"Written_Policy"."PREMIUM" ,
									"Written_Policy"."FEDERAL_OBLIGATION" ,
									"Written_Policy"."ISSUING_COMPANY" ,
									"Written_Policy"."LOCATION" ,
									"Written_Policy"."PROJECT_STATE" ,
									"Direct_UnderWriting"."Policy_Number" ,
									"Direct_UnderWriting"."Accounting_Period_Date" ,
									"Written_Policy"."TYPE_OF_BOND" ,
									"Written_Policy"."CLOSED_DATE" ,
									substring("Direct_UnderWriting"."Accounting_Period_Date", 6, 2)
						) "T0" 

		/*Gather info for etl_controller*/
			
		SET @vn_last_processed_event_id  =  SCOPE_IDENTITY()
		SELECT  @vn_max_event_id  =  ISNULL(@vn_last_processed_event_id,
		                                 @vn_max_event_id)
                                         
		SET @vs_user_message  =  'Quarterly Surety Report tables for ' + @vsAccountingPeriod + ' have been loaded'

	ENDPROC:

		SET @vdt_process_end_datetime  =  CURRENT_TIMESTAMP
                                         
		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name  =  @vs_process_name,
		   @pn_rows_processed  =  @vn_rows_processed,
		   @pdt_data_datetime  =  @vdt_data_datetime,
		   @pdt_process_start_datetime  =  @vdt_process_start_datetime,
		   @pdt_process_end_datetime  =  @vdt_process_end_datetime,
		   @pn_error_number  =  @vn_error, @ps_comment  =  @vs_user_message,
		   @pn_max_processed_event_id  =  @vn_max_event_id						
						
		COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime  =  CURRENT_TIMESTAMP

        SET @vs_user_message  =  'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name  =  @vs_process_name,
            @pn_rows_processed  =  @vn_rows_processed,
            @pdt_process_start_datetime  =  @vdt_process_start_datetime,
            @pdt_data_datetime  =  @vdt_data_datetime,
            @pdt_process_end_datetime  =  @vdt_process_end_datetime,
            @pn_error_number  =  @vn_error, @ps_comment  =  @vs_user_message,
            @pn_max_processed_event_id  =  @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name  =  @vs_process_name,
            @object_name  =  @vs_object_name, @user_message  =  @vs_user_message,
            @status  =  0, @remedy  =  'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message  =  ERROR_MESSAGE() ;
        SET @vn_error_severity  =  ERROR_SEVERITY() ;
        SET @vn_error_state  =  ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

