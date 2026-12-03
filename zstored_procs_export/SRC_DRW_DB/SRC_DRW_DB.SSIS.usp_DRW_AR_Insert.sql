-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_AR_Insert


CREATE PROC [SSIS].[usp_DRW_AR_Insert]
AS /*****************************************************************************
	**		Name:	dbo.usp_DRW_AR_Insert
	**		Desc:	add description here
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		09/24/2012	Gray Eastaugh	Initial version
	**		11/27/2012	Tom Pickrell	Update proc for subid >= 1000000
	**		01/09/2014	Gray Eastaugh	Update to correct audit numbers for non premium transactions (ie. 2 for commission etc.)
	**		06/04/2014	Gray Eastaugh	Update to include policies for Risk location Canada    
	**		02/17/2015	Tom Pickrell	Convert carrier AWSLIC to DSI
	**		07/17/2015	Tom Pickrell	Convert carrier AWSIC to DNA
	**		05/24/2016	Gray Eastaugh	Fix for NULL audit numbers on Tax trasactions		
	**		06/10/2016	Gray Eastaugh	Fix for prior history transactions changes, settlement due date, allocation status, allocated amounts (new for updates outside of partition date)
	**		01/18/2021	Tom Pickrell	Update for dragon EDW2
	**		12/13/2023	Tom Pickrell	Update for openbox EDW2
	**		01/24/2025	Vl.Savchuk		_IN table(s) usage removed
	******************************************************************************/

    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 
			
        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'STG_ACCOUNT_PREM_ALLOC_PERCENT' )
            DROP TABLE EDW_Staging.dbo.STG_ACCOUNT_PREM_ALLOC_PERCENT;  -- select count(0) from EDW_STAGING.dbo.STG_ACCOUNT_PREM_ALLOC_PERCENT (464765)

        SELECT  T1_DETAIL.DARWIN_TRX_ID ,
                T1_DETAIL.ASLOB ,
                T1_DETAIL.EDWLOBCODE ,
                T1_DETAIL.POLICY_ACCOUNT_STATE ,
                T1_DETAIL.POLICY_SUBID ,
                T1_DETAIL.COVERAGE ,
                CASE WHEN ISNULL(CAST(T2_SUMMARY.PREM_SUMMARY AS FLOAT), 0) <> 0
                     THEN CAST(ISNULL(T1_DETAIL.PREM_DETAIL, 0) AS FLOAT)
                          / CAST(ISNULL(T2_SUMMARY.PREM_SUMMARY, 0) AS FLOAT)
                     ELSE 0
                END AS PercentOfPrem ,
                PREM_DETAIL
        INTO    EDW_Staging.dbo.STG_ACCOUNT_PREM_ALLOC_PERCENT
        FROM    ( SELECT    DARWIN_TRX_ID ,
                            COVERAGE ,
                            ASLOB ,
                            EDWLOBCODE ,
                            POLICY_SUBID ,
                            POLICY_ACCOUNT_STATE ,
                            SUM(CAST(PREMAMT AS MONEY)) AS PREM_DETAIL
                  FROM      SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
                  GROUP BY  DARWIN_TRX_ID ,
                            ASLOB ,
                            EDWLOBCODE ,
                            POLICY_ACCOUNT_STATE ,
                            POLICY_SUBID ,
                            COVERAGE
                ) T1_DETAIL
                INNER JOIN ( SELECT DARWIN_TRX_ID ,
                                    SUM(CAST(PREMAMT AS MONEY)) AS PREM_SUMMARY
                             FROM   SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
                             GROUP BY DARWIN_TRX_ID
                           ) T2_SUMMARY ON T1_DETAIL.DARWIN_TRX_ID = T2_SUMMARY.DARWIN_TRX_ID;

        CREATE INDEX idx_drgar_prem_percent_1 ON EDW_Staging.dbo.STG_ACCOUNT_PREM_ALLOC_PERCENT (DARWIN_TRX_ID);

        IF NOT EXISTS ( SELECT  *
                        FROM    SRC_DRW_DB.sys.stats
                        WHERE   name = 'st_DRG_AR_STG_ACCOUNT_PREM_ALLOC_PERCENT' )
            BEGIN
                CREATE STATISTICS st_DRG_AR_STG_ACCOUNT_PREM_ALLOC_PERCENT ON EDW_Staging.dbo.STG_ACCOUNT_PREM_ALLOC_PERCENT (DARWIN_TRX_ID);
            END;


        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'STG_ACCOUNT_BILL_DRW' )
            DROP TABLE EDW_Staging.dbo.STG_ACCOUNT_BILL_DRW;



-- Build BILL TABLE 
        SELECT  CASE WHEN LEN(T3.SUBID) < 6
                     THEN LTRIM(RTRIM(ISNULL(T3.SUBPOLICYNO,
                                             REPLICATE('0', 6 - LEN(T3.SUBID))
                                             + T3.SUBID))) + '/'
                          + REPLICATE('0', 6 - LEN(T3.SUBID)) + T3.SUBID
                     ELSE LTRIM(RTRIM(ISNULL(T3.SUBPOLICYNO, T3.SUBID))) + '/'
                          + T3.SUBID
                END AS EDW_PolicyNumber ,
                'DSD' + CONVERT(VARCHAR(20), TRX_ALLOC.POLICY_SUBID)
                + ISNULL(TRX_ALLOC.POLICY_ACCOUNT_STATE, INSURED_STATE) AS DIRECT_MSTR_PLCY_BE_ID ,
                T1.BILL_ID ,
                T1.CUSTOMER_ID ,
                BILL_PREPARED_DATE ,
                PAYMENT_DUE_DATE ,
                BILL_PLAN ,
                BILL_TYPE ,
                T1.BILL_DELIVERY_TYPE ,
                BILL_STATUS ,
                T1.LASTUPDATE_DATE ,
                T1.LASTUPDATE_BY ,
                CONTACT_ID ,
                CASE WHEN LEN(T1.SUBID) < 6
                     THEN REPLICATE('0', 6 - LEN(T1.SUBID)) + T1.SUBID
                     ELSE T1.SUBID
                END AS SUBID ,
                INVOICE_NUM ,
                SHOW_BILL ,
                T1.CREATED_DATE ,
                BOOKING_DATE ,
                CASE WHEN BILL_TYPE <> 'Dummy'
                     THEN LEFT(CONVERT(VARCHAR(10), BOOKING_DATE, 111), 4)
                          + 'M' + SUBSTRING(CONVERT(VARCHAR(10), BOOKING_DATE, 111),
                                            6, 2) + 'D'
                          + RIGHT(CONVERT(VARCHAR(10), BOOKING_DATE, 111), 2)
                     ELSE LEFT(CONVERT(VARCHAR(10), T1.CREATED_DATE, 111), 4)
                          + 'M'
                          + SUBSTRING(CONVERT(VARCHAR(10), T1.CREATED_DATE, 111),
                                      6, 2) + 'D'
                          + RIGHT(CONVERT(VARCHAR(10), T1.CREATED_DATE, 111),
                                  2)
                END AS EDW_ACCOUNTING_DATE ,
                CASE WHEN BILL_TYPE <> 'Dummy'
                     THEN LEFT(CONVERT(VARCHAR(10), BOOKING_DATE, 111), 4)
                          + 'M' + SUBSTRING(CONVERT(VARCHAR(10), BOOKING_DATE, 111),
                                            6, 2) + 'D'
                          + RIGHT(CONVERT(VARCHAR(10), BOOKING_DATE, 111), 2)
                     ELSE LEFT(CONVERT(VARCHAR(10), T1.CREATED_DATE, 111), 4)
                          + 'M'
                          + SUBSTRING(CONVERT(VARCHAR(10), T1.CREATED_DATE, 111),
                                      6, 2) + 'D'
                          + RIGHT(CONVERT(VARCHAR(10), T1.CREATED_DATE, 111),
                                  2)
                END AS EDW_ENTRY_DATE ,
                SUM(CAST(ISNULL(TOT_NET_DUE, 0) AS MONEY)) AS TOT_NET_DUE ,
                PROGRAM_BUSINESS ,
                PRODCONTACTID ,
                BILL_ITEM_ID ,
                T3.SUBPOLICYNO ,
                TRX_EFF_DATE ,
                COVERAGE_NAME ,
                INSURED_NAME ,
                INSURED_ACCID ,
                COMM_PCT ,
                SUM(CAST(ISNULL(GROSS_PRM, 0) AS MONEY)
                    * CASE WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) <> 0 THEN 1
                           WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) = 0 THEN 0
                           ELSE ISNULL(TRX_ALLOC.PercentOfPrem, 1)
                      END) AS GROSS_PRM ,
                SUM(CAST(ISNULL(COMM_AMT, 0) AS MONEY)
                    * CASE WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) <> 0 THEN 1
                           WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) = 0 THEN 0
                           ELSE ISNULL(TRX_ALLOC.PercentOfPrem, 1)
                      END) AS COMM_AMT ,
                SUM(CAST(ISNULL(SURCHARGE, 0) AS MONEY)
                    * CASE WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) <> 0 THEN 1
                           WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) = 0 THEN 0
                           ELSE ISNULL(TRX_ALLOC.PercentOfPrem, 1)
                      END) AS SURCHARGE ,
                SUM(CAST(ISNULL(STATE_TAX, 0) AS MONEY)
                    * CASE WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) <> 0 THEN 1
                           WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) = 0 THEN 0
                           ELSE ISNULL(TRX_ALLOC.PercentOfPrem, 1)
                      END) AS STATE_TAX ,
                SUM(CAST(ISNULL(HANDLING_FEE, 0) AS MONEY)
                    * CASE WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) <> 0 THEN 1
                           WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) = 0 THEN 0
                           ELSE ISNULL(TRX_ALLOC.PercentOfPrem, 1)
                      END) AS HANDLING_FEE ,
                SUM(CAST(ISNULL(NET_DUE_AMT, 0) AS MONEY)
                    * CASE WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) <> 0 THEN 1
                           WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) = 0 THEN 0
                           ELSE ISNULL(TRX_ALLOC.PercentOfPrem, 1)
                      END) AS NET_DUE_AMT ,
                SUM(CAST(ISNULL(TOT_PAYMENTS_APPLIED_AMT, 0) AS MONEY)
                    * CASE WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) <> 0 THEN 1
                           WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) = 0 THEN 0
                           ELSE ISNULL(TRX_ALLOC.PercentOfPrem, 1)
                      END) AS TOT_PAYMENTS_APPLIED_AMT ,
                SUM(CAST(ISNULL(GROSS_PREMIUM_ORIGINAL, 0) AS MONEY)
                    * CASE WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) <> 0 THEN 1
                           WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) = 0 THEN 0
                           ELSE ISNULL(TRX_ALLOC.PercentOfPrem, 1)
                      END) AS GROSS_PRM_ORIG ,
                SUM(CAST(ISNULL(COMMISSION_AMOUNT_ORIGINAL, 0) AS MONEY)
                    * CASE WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) <> 0 THEN 1
                           WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) = 0 THEN 0
                           ELSE ISNULL(TRX_ALLOC.PercentOfPrem, 1)
                      END) AS COMM_AMT_ORIG ,
                SUM(CAST(ISNULL(SURCHARGE_ORIGINAL, 0) AS MONEY)
                    * CASE WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) <> 0 THEN 1
                           WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) = 0 THEN 0
                           ELSE ISNULL(TRX_ALLOC.PercentOfPrem, 1)
                      END) AS SURCHARGE_ORIG ,
                SUM(CAST(ISNULL(TAX_ORIGINAL, 0) AS MONEY)
                    * CASE WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) <> 0 THEN 1
                           WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) = 0 THEN 0
                           ELSE ISNULL(TRX_ALLOC.PercentOfPrem, 1)
                      END) AS TAX_ORIG ,
                SUM(CAST(ISNULL(MISC_FEE_ORIGINAL, 0) AS MONEY)
                    * CASE WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) <> 0 THEN 1
                           WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) = 0 THEN 0
                           ELSE ISNULL(TRX_ALLOC.PercentOfPrem, 1)
                      END) AS MISC_FEE_ORIGINAL ,
                SUM(CAST(ISNULL(NET_DUE_AMOUNT_ORIGINAL, 0) AS MONEY)
                    * CASE WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) <> 0 THEN 1
                           WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) = 0 THEN 0
                           ELSE ISNULL(TRX_ALLOC.PercentOfPrem, 1)
                      END) AS NET_DUE_AMT_ORIG ,
                SUM(CAST(ISNULL(TOT_PAYMENTS_APPLIED_AMT_ORIG, 0) AS MONEY)
                    * CASE WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) <> 0 THEN 1
                           WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) = 0 THEN 0
                           ELSE ISNULL(TRX_ALLOC.PercentOfPrem, 1)
                      END) AS TOT_PAYMENTS_APPLIED_AMT_ORIG ,
                ISNULL(T2.CURRENCY_ISO_CODE, 'USD') AS CURRENCY_ISO_CODE ,
                T2.BILL_DELIVERY_TYPE AS BILL_DELIVERY_TYPE_BI ,
                T2.LASTUPDATE_DATE AS LASTUPDATE_DATE_BI ,
                T2.LASTUPDATE_BY AS LASTUPDATE_BY_BI ,
                DARWIN_TRXID ,
                INSURED_STATE ,
                CASE WHEN T2.CARRIER = 'AWNAC' THEN 'NUIC'
                     WHEN T2.CARRIER = 'AWSLIC' THEN 'DSI'
                     WHEN T2.CARRIER = 'AWSIC' THEN 'DNA'
                     ELSE T2.CARRIER
                END AS CARRIER ,
                MCARE ,
                INVOICE_NOTES ,
                REFUND ,
                REFUND_REASON ,
                REFUND_DATE ,
                T2.CREATED_DATE AS CREATED_DATE_BI ,
                SUM(CAST(ISNULL(MISC_FEE, 0) AS MONEY)
                    * CASE WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) <> 0 THEN 1
                           WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                                AND CAST(NET_DUE_AMT AS MONEY) = 0 THEN 0
                           ELSE ISNULL(TRX_ALLOC.PercentOfPrem, 1)
                      END) AS MISC_FEE ,
                MISC_FEE_TYPE ,
                MISC_FEE_TYPE_DESC ,
                PATIENT_COMP_TYPE ,
                INVOICE_STATUS ,
                USAA_NUMBER ,
                EMAIL_LAWYERS_GROUP ,
                INSURED_ADDRESS ,
                INSURED_CITY ,
                INSURED_ZIP_CODE ,
                T2.TRANSACTION_TYPE ,
                TRANSACTION_REASON ,
                TRANSACTION_COMMENTS ,
                BRANCH ,
                DEPARTMENT_CODE ,
                T2.BRANCHDESC ,
                BUSINESSUNITCODE ,
                BUSINESS_TYPE ,
                PRODUCTION_SEGMENT ,
                CAST(T3.SUBEFFDATE AS DATE) AS InceptionDate ,
                CAST(T3.SUBEXPDATE AS DATE) AS ExpiryDate ,
                LEFT(CONVERT(VARCHAR(10), T3.SUBEFFDATE, 111), 4) + 'M'
                + SUBSTRING(CONVERT(VARCHAR(10), T3.SUBEFFDATE, 111), 6, 2)
                + 'D' + RIGHT(CONVERT(VARCHAR(10), T3.SUBEFFDATE, 111), 2) AS InceptionDate_EDW ,
                LEFT(CONVERT(VARCHAR(10), T3.SUBEXPDATE, 111), 4) + 'M'
                + SUBSTRING(CONVERT(VARCHAR(10), T3.SUBEXPDATE, 111), 6, 2)
                + 'D' + RIGHT(CONVERT(VARCHAR(10), T3.SUBEXPDATE, 111), 2) AS ExpiryDate_EDW ,
                CAST(ISNULL(TRX_ALLOC.EDWLOBCODE, '-9999') AS VARCHAR(10)) AS EDWLOBCODE ,
                CAST(CAST(ISNULL(TRX_ALLOC.ASLOB, '-9999') AS INT) AS VARCHAR(10)) AS ASLOB ,
                CAST('DRP' + CAST(CSTMR.CUSTOMER_PRODID AS VARCHAR(20)) AS VARCHAR(25)) AS EDWBrokerCode ,
                CAST('DRA' + CAST(T3.SUBACCID AS VARCHAR(20)) AS VARCHAR(25)) AS EDWAssuredCode ,
                CASE WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                          AND CAST(NET_DUE_AMT AS MONEY) <> 0 THEN 1
                     WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                          AND CAST(NET_DUE_AMT AS MONEY) = 0 THEN 0
                     ELSE ISNULL(TRX_ALLOC.PercentOfPrem, 1)
                END AS PERCENT_OF_TOTAL_PREM ,
                CASE WHEN BILL_STATUS = 'Paid' THEN 'Fully Allocated'
                     WHEN BILL_STATUS = 'Reallocated' THEN 'Uncoded'
                     WHEN BILL_STATUS <> 'Paid'
                          AND CAST(ISNULL(TOT_PAYMENTS_APPLIED_AMT, 0) AS MONEY) <> 0
                     THEN 'Partially Allocated'
                     ELSE 'Fully Unallocated'
                END AS EDWAllocationStatus ,
                CASE 
					WHEN (
								(
								CARRIER_ABBREV IN (
								'AWAU',
								'AWRE',
								'DNA',
								'DSI',
								'VSIC',
								'CIC', 'CSIC', 'PRIC', 'GAIC', 'AWSIC','AWSLIC' ,
								'NUIC'
								)
								OR CARRIER='AWAU'
								)-- AND NOT (RISK_LOC_CTRY_CD = 'CANAD' AND Transaction_Insurer_Code ='DNA'  )
							AND  t1.BOOKING_DATE >='1/1/2018'
							) THEN '0'
				WHEN CARRIER = 'AWAU'
                     THEN CASE 
		-- LEXINGTON is N/A for Dragon
		-- when CONVERT(DATETIME,POLICY_EFF_DATE) >= '07/01/2004' and  CONVERT(DATETIME,POLICY_EFF_DATE) <= '12/31/2004' then  '0' 
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) < '01/01/2008'
                               THEN '0.85'
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) > '12/31/2007'
                               THEN '0.7'
                               ELSE '0'
                          END
                     WHEN CARRIER_ABBREV IN ( 'AWNAC', 'NUIC' )
                     THEN CASE
			-- LEXINGTON is N/A for Dragon
			-- when CONVERT(DATETIME,POLICY_EFF_DATE) >= '07/01/2004' and  CONVERT(DATETIME,POLICY_EFF_DATE) <= '12/31/2004' then  '0' 
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) >= '12/31/2006'
                                    AND ISNULL(TRX_ALLOC.POLICY_ACCOUNT_STATE,
                                               INSURED_STATE) = 'FL'
                               THEN '0.50'
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) < '01/01/2008'
                                    AND ISNULL(TRX_ALLOC.POLICY_ACCOUNT_STATE,
                                               INSURED_STATE) <> 'FL'
                               THEN '0.85'
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) > '12/31/2007'
                                    AND ISNULL(TRX_ALLOC.POLICY_ACCOUNT_STATE,
                                               INSURED_STATE) <> 'FL'
                               THEN '0.70'
                               ELSE '0'
                          END
                     WHEN CARRIER_ABBREV = 'AWRE'
                     THEN CASE WHEN CONVERT(DATETIME, POLICY_EFF_DATE) > '02/29/2008'
                                    AND ISNULL(TRX_ALLOC.POLICY_ACCOUNT_STATE,
                                               INSURED_STATE) = 'FL'
                               THEN '0.50'
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) > '02/29/2008'
                                    AND ISNULL(TRX_ALLOC.POLICY_ACCOUNT_STATE,
                                               INSURED_STATE) <> 'FL'
                               THEN '0.70'
                               ELSE '0'
                          END
                     WHEN CARRIER_ABBREV IN ( 'DNA', 'CIC', 'CSIC', 'PRIC',
                                              'GAIC', 'AWSIC' )
                     THEN CASE WHEN CONVERT(DATETIME, POLICY_EFF_DATE) < '10/20/2008'
                               THEN '0'
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) >= '10/20/2008'
                                    AND ISNULL(TRX_ALLOC.POLICY_ACCOUNT_STATE,
                                               INSURED_STATE) = 'FL'
                               THEN '0.50'
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) >= '10/20/2008'
                                    AND ISNULL(TRX_ALLOC.POLICY_ACCOUNT_STATE,
                                               INSURED_STATE) <> 'FL'
                               THEN '0.70'
                               ELSE '0'
                          END
                     WHEN CARRIER_ABBREV IN ( 'DSI', 'AWSLIC' )
                     THEN CASE WHEN CONVERT(DATETIME, POLICY_EFF_DATE) < '10/20/2008'
                               THEN '0'
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) >= '10/20/2008'
                                    AND CONVERT(DATETIME, POLICY_EFF_DATE) < '01/01/2010'
                               THEN '0.63'
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) >= '01/01/2010'
                               THEN '0.70'
                               ELSE '0'
                          END
                     ELSE '0'
                END TransactionICP ,
                CASE WHEN CONVERT(DATETIME, POLICY_EFF_DATE) >= '01/01/2008'
                     THEN 'Gross'
                     ELSE 'Net'
                END AS TransactionICPFlag ,
                COVERAGE ,
                CASE WHEN CAST(ISNULL(GROSS_PRM, 0) AS MONEY) <> 0 
                     THEN 'DT' + CONVERT(VARCHAR(10), DARWIN_TRXID)
                          + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(COVERAGE,
                                                              ' ', ''), '/',
                                                              ''), '-', ''),
                                                           '&', ''), 25))))
                          + '1'
                     WHEN CAST(ISNULL(GROSS_PRM, 0) AS MONEY) = 0
                          AND CAST(ISNULL(COMM_AMT, 0) AS MONEY) <> 0
                     THEN 'DT' + CONVERT(VARCHAR(10), DARWIN_TRXID)
                          + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(COVERAGE,
                                                              ' ', ''), '/',
                                                              ''), '-', ''),
                                                           '&', ''), 25))))
                          + '2'
                     WHEN CAST(ISNULL(GROSS_PRM, 0) AS MONEY) = 0
                          AND CAST(ISNULL(MISC_FEE, 0) AS MONEY) <> 0
                     THEN 'DT' + CONVERT(VARCHAR(10), DARWIN_TRXID)
                          + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(COVERAGE,
                                                              ' ', ''), '/',
                                                              ''), '-', ''),
                                                           '&', ''), 25))))
                          + '3'
                     WHEN CAST(ISNULL(GROSS_PRM, 0) AS MONEY) = 0
                          AND CAST(ISNULL(SURCHARGE, 0) AS MONEY) <> 0
                     THEN 'DT' + CONVERT(VARCHAR(10), DARWIN_TRXID)
                          + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(COVERAGE,
                                                              ' ', ''), '/',
                                                              ''), '-', ''),
                                                           '&', ''), 25))))
                          + '4'
					  WHEN CAST(ISNULL(GROSS_PRM, 0) AS MONEY) = 0 
						   AND  CAST(ISNULL(STATE_TAX, 0) AS MONEY) <> 0
					  THEN 'DT' + CONVERT(VARCHAR(10), DARWIN_TRXID)
                          + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(COVERAGE,
                                                              ' ', ''), '/',
                                                              ''), '-', ''),
                                                           '&', ''), 25))))
                          + '5'
					  WHEN CAST(ISNULL(GROSS_PRM, 0) AS MONEY) = 0 
						   AND  CAST(ISNULL(HANDLING_FEE, 0) AS MONEY) <> 0
					  THEN 'DT' + CONVERT(VARCHAR(10), DARWIN_TRXID)
                          + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(COVERAGE,
                                                              ' ', ''), '/',
                                                              ''), '-', ''),
                                                           '&', ''), 25))))
                          + '7'
                END AS AuditNumber
        INTO    EDW_Staging.dbo.STG_ACCOUNT_BILL_DRW
        FROM    SRC_DRW_DB.dbo.EDW_AR_CUSTOMER_BILL T1
                LEFT OUTER JOIN SRC_DRW_DB.dbo.EDW_AR_CUSTOMER_BILL_ITEM T2 ON T1.BILL_ID = T2.BILL_ID
                LEFT OUTER JOIN SRC_DRW_DB.dbo.EDW_AR_CUSTOMER CSTMR ON T1.CUSTOMER_ID = CSTMR.CUSTOMER_ID
                LEFT OUTER JOIN SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC T3 ON T1.SUBID = T3.SUBID
                LEFT OUTER JOIN EDW_Staging.dbo.STG_ACCOUNT_PREM_ALLOC_PERCENT TRX_ALLOC ON T2.DARWIN_TRXID = TRX_ALLOC.DARWIN_TRX_ID
        WHERE   T1.CUSTOMER_ID <> '11431' -- APA Business not included at this point
GROUP BY        T1.BILL_ID ,
                T1.CUSTOMER_ID ,
                CASE WHEN LEN(T3.SUBID) < 6
                     THEN LTRIM(RTRIM(ISNULL(T3.SUBPOLICYNO,
                                             REPLICATE('0', 6 - LEN(T3.SUBID))
                                             + T3.SUBID))) + '/'
                          + REPLICATE('0', 6 - LEN(T3.SUBID)) + T3.SUBID
                     ELSE LTRIM(RTRIM(ISNULL(T3.SUBPOLICYNO, T3.SUBID))) + '/'
                          + T3.SUBID
                END ,
                'DSD' + CONVERT(VARCHAR(20), TRX_ALLOC.POLICY_SUBID)
                + ISNULL(TRX_ALLOC.POLICY_ACCOUNT_STATE, INSURED_STATE) ,
                T1.BILL_PREPARED_DATE ,
                T1.PAYMENT_DUE_DATE ,
                T1.BILL_PLAN ,
                T1.BILL_TYPE ,
                T1.BILL_DELIVERY_TYPE ,
                T1.BILL_STATUS ,
                T1.LASTUPDATE_DATE ,
                T1.LASTUPDATE_BY ,
                T1.CONTACT_ID ,
                T1.SUBID ,
                T1.INVOICE_NUM ,
                T1.SHOW_BILL ,
                T1.CREATED_DATE ,
                T1.BOOKING_DATE ,
                CASE WHEN BILL_TYPE <> 'Dummy'
                     THEN LEFT(CONVERT(VARCHAR(10), BOOKING_DATE, 111), 4)
                          + 'M' + SUBSTRING(CONVERT(VARCHAR(10), BOOKING_DATE, 111),
                                            6, 2) + 'D'
                          + RIGHT(CONVERT(VARCHAR(10), BOOKING_DATE, 111), 2)
                     ELSE LEFT(CONVERT(VARCHAR(10), T1.CREATED_DATE, 111), 4)
                          + 'M'
                          + SUBSTRING(CONVERT(VARCHAR(10), T1.CREATED_DATE, 111),
                                      6, 2) + 'D'
                          + RIGHT(CONVERT(VARCHAR(10), T1.CREATED_DATE, 111),
                                  2)
                END ,
                CASE WHEN BILL_TYPE <> 'Dummy'
                     THEN LEFT(CONVERT(VARCHAR(10), BOOKING_DATE, 111), 4)
                          + 'M' + SUBSTRING(CONVERT(VARCHAR(10), BOOKING_DATE, 111),
                                            6, 2) + 'D'
                          + RIGHT(CONVERT(VARCHAR(10), BOOKING_DATE, 111), 2)
                     ELSE LEFT(CONVERT(VARCHAR(10), T1.CREATED_DATE, 111), 4)
                          + 'M'
                          + SUBSTRING(CONVERT(VARCHAR(10), T1.CREATED_DATE, 111),
                                      6, 2) + 'D'
                          + RIGHT(CONVERT(VARCHAR(10), T1.CREATED_DATE, 111),
                                  2)
                END ,
                T1.PROGRAM_BUSINESS ,
                T1.PRODCONTACTID ,
                T2.BILL_ITEM_ID ,
                T3.SUBPOLICYNO ,
                T2.TRX_EFF_DATE ,
                T2.COVERAGE_NAME ,
                T2.INSURED_NAME ,
                T2.INSURED_ACCID ,
                T2.COMM_PCT ,
                ISNULL(T2.CURRENCY_ISO_CODE, 'USD') ,
                T2.BILL_DELIVERY_TYPE ,
                T2.TOT_PAYMENTS_APPLIED_AMT ,
                T2.LASTUPDATE_DATE ,
                T2.LASTUPDATE_BY ,
                T2.DARWIN_TRXID ,
                T2.INSURED_STATE ,
                CASE WHEN T2.CARRIER = 'AWNAC' THEN 'NUIC'
                     WHEN T2.CARRIER = 'AWSLIC' THEN 'DSI'
                     WHEN T2.CARRIER = 'AWSIC' THEN 'DNA'
                     ELSE T2.CARRIER
                END ,
                T2.MCARE ,
                T2.INVOICE_NOTES ,
                T2.REFUND ,
                T2.REFUND_REASON ,
                T2.REFUND_DATE ,
                T2.CREATED_DATE ,
                T2.MISC_FEE_TYPE ,
                T2.MISC_FEE_TYPE_DESC ,
                T2.PATIENT_COMP_TYPE ,
                T2.INVOICE_STATUS ,
                T2.USAA_NUMBER ,
                T2.EMAIL_LAWYERS_GROUP ,
                T2.INSURED_ADDRESS ,
                T2.INSURED_CITY ,
                T2.INSURED_ZIP_CODE ,
                T2.TRANSACTION_TYPE ,
                T2.TRANSACTION_REASON ,
                T2.TRANSACTION_COMMENTS ,
                T2.BRANCH ,
                T2.DEPARTMENT_CODE ,
                T2.BRANCHDESC ,
                T2.BUSINESSUNITCODE ,
                T2.BUSINESS_TYPE ,
                T2.PRODUCTION_SEGMENT ,
                CAST(T3.SUBEFFDATE AS DATE) ,
                CAST(T3.SUBEXPDATE AS DATE) ,
                LEFT(CONVERT(VARCHAR(10), T3.SUBEFFDATE, 111), 4) + 'M'
                + SUBSTRING(CONVERT(VARCHAR(10), T3.SUBEFFDATE, 111), 6, 2)
                + 'D' + RIGHT(CONVERT(VARCHAR(10), T3.SUBEFFDATE, 111), 2) ,
                LEFT(CONVERT(VARCHAR(10), T3.SUBEXPDATE, 111), 4) + 'M'
                + SUBSTRING(CONVERT(VARCHAR(10), T3.SUBEXPDATE, 111), 6, 2)
                + 'D' + RIGHT(CONVERT(VARCHAR(10), T3.SUBEXPDATE, 111), 2) ,
                CAST(ISNULL(TRX_ALLOC.EDWLOBCODE, '-9999') AS VARCHAR(10)) ,
                CAST(CAST(ISNULL(TRX_ALLOC.ASLOB, '-9999') AS INT) AS VARCHAR(10)) ,
                CAST('DRP' + CAST(CSTMR.CUSTOMER_PRODID AS VARCHAR(20)) AS VARCHAR(25)) ,
                CAST('DRA' + CAST(T3.SUBACCID AS VARCHAR(20)) AS VARCHAR(25)) ,
                CASE WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                          AND CAST(NET_DUE_AMT AS MONEY) <> 0 THEN 1
                     WHEN ISNULL(TRX_ALLOC.PercentOfPrem, 1) = 0
                          AND CAST(NET_DUE_AMT AS MONEY) = 0 THEN 0
                     ELSE ISNULL(TRX_ALLOC.PercentOfPrem, 1)
                END ,
                CASE WHEN BILL_STATUS = 'Paid' THEN 'Fully Allocated'
                     WHEN BILL_STATUS = 'Reallocated' THEN 'Uncoded'
                     WHEN BILL_STATUS <> 'Paid'
                          AND CAST(ISNULL(TOT_PAYMENTS_APPLIED_AMT, 0) AS MONEY) <> 0
                     THEN 'Partially Allocated'
                     ELSE 'Fully Unallocated'
                END ,
                CASE 
				WHEN (
								(
								CARRIER_ABBREV IN (
								'AWAU',
								'AWRE',
								'DNA',
								'DSI',
								'VSIC',
								'CIC', 'CSIC', 'PRIC', 'GAIC', 'AWSIC','AWSLIC' ,
								'NUIC'
								)
								OR CARRIER='AWAU'
								)-- AND NOT (RISK_LOC_CTRY_CD = 'CANAD' AND Transaction_Insurer_Code ='DNA'  )
							AND  t1.BOOKING_DATE >='1/1/2018'
							) THEN '0'
				WHEN CARRIER = 'AWAU'
                     THEN CASE 
		-- LEXINGTON is N/A for Dragon
		-- when CONVERT(DATETIME,POLICY_EFF_DATE) >= '07/01/2004' and  CONVERT(DATETIME,POLICY_EFF_DATE) <= '12/31/2004' then  '0' 
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) < '01/01/2008'
                               THEN '0.85'
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) > '12/31/2007'
                               THEN '0.7'
                               ELSE '0'
                          END
                     WHEN CARRIER_ABBREV IN ( 'AWNAC', 'NUIC' )
                     THEN CASE
			-- LEXINGTON is N/A for Dragon
			-- when CONVERT(DATETIME,POLICY_EFF_DATE) >= '07/01/2004' and  CONVERT(DATETIME,POLICY_EFF_DATE) <= '12/31/2004' then  '0' 
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) >= '12/31/2006'
                                    AND ISNULL(TRX_ALLOC.POLICY_ACCOUNT_STATE,
                                               INSURED_STATE) = 'FL'
                               THEN '0.50'
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) < '01/01/2008'
                                    AND ISNULL(TRX_ALLOC.POLICY_ACCOUNT_STATE,
                                               INSURED_STATE) <> 'FL'
                               THEN '0.85'
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) > '12/31/2007'
                                    AND ISNULL(TRX_ALLOC.POLICY_ACCOUNT_STATE,
                                               INSURED_STATE) <> 'FL'
                               THEN '0.70'
                               ELSE '0'
                          END
                     WHEN CARRIER_ABBREV = 'AWRE'
                     THEN CASE WHEN CONVERT(DATETIME, POLICY_EFF_DATE) > '02/29/2008'
                                    AND ISNULL(TRX_ALLOC.POLICY_ACCOUNT_STATE,
                                               INSURED_STATE) = 'FL'
                               THEN '0.50'
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) > '02/29/2008'
                                    AND ISNULL(TRX_ALLOC.POLICY_ACCOUNT_STATE,
                                               INSURED_STATE) <> 'FL'
                               THEN '0.70'
                               ELSE '0'
                          END
                     WHEN CARRIER_ABBREV IN ( 'DNA', 'CIC', 'CSIC', 'PRIC',
                                              'GAIC', 'AWSIC' )
                     THEN CASE WHEN CONVERT(DATETIME, POLICY_EFF_DATE) < '10/20/2008'
                               THEN '0'
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) >= '10/20/2008'
                                    AND ISNULL(TRX_ALLOC.POLICY_ACCOUNT_STATE,
                                               INSURED_STATE) = 'FL'
                               THEN '0.50'
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) >= '10/20/2008'
                                    AND ISNULL(TRX_ALLOC.POLICY_ACCOUNT_STATE,
                                               INSURED_STATE) <> 'FL'
                               THEN '0.70'
                               ELSE '0'
                          END
                     WHEN CARRIER_ABBREV IN ( 'DSI', 'AWSLIC' )
                     THEN CASE WHEN CONVERT(DATETIME, POLICY_EFF_DATE) < '10/20/2008'
                               THEN '0'
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) >= '10/20/2008'
                                    AND CONVERT(DATETIME, POLICY_EFF_DATE) < '01/01/2010'
                               THEN '0.63'
                               WHEN CONVERT(DATETIME, POLICY_EFF_DATE) >= '01/01/2010'
                               THEN '0.70'
                               ELSE '0'
                          END
                     ELSE '0'
                END ,
                CASE WHEN CONVERT(DATETIME, POLICY_EFF_DATE) >= '01/01/2008'
                     THEN 'Gross'
                     ELSE 'Net'
                END ,
                COVERAGE ,
                CASE WHEN CAST(ISNULL(GROSS_PRM, 0) AS MONEY) <> 0
                     THEN 'DT' + CONVERT(VARCHAR(10), DARWIN_TRXID)
                          + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(COVERAGE,
                                                              ' ', ''), '/',
                                                              ''), '-', ''),
                                                           '&', ''), 25))))
                          + '1'
                     WHEN CAST(ISNULL(GROSS_PRM, 0) AS MONEY) = 0
                          AND CAST(ISNULL(COMM_AMT, 0) AS MONEY) <> 0
                     THEN 'DT' + CONVERT(VARCHAR(10), DARWIN_TRXID)
                          + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(COVERAGE,
                                                              ' ', ''), '/',
                                                              ''), '-', ''),
                                                           '&', ''), 25))))
                          + '2'
                     WHEN CAST(ISNULL(GROSS_PRM, 0) AS MONEY) = 0
                          AND CAST(ISNULL(MISC_FEE, 0) AS MONEY) <> 0
                     THEN 'DT' + CONVERT(VARCHAR(10), DARWIN_TRXID)
                          + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(COVERAGE,
                                                              ' ', ''), '/',
                                                              ''), '-', ''),
                                                           '&', ''), 25))))
                          + '3'
                     WHEN CAST(ISNULL(GROSS_PRM, 0) AS MONEY) = 0
                          AND CAST(ISNULL(SURCHARGE, 0) AS MONEY) <> 0
                     THEN 'DT' + CONVERT(VARCHAR(10), DARWIN_TRXID)
                          + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(COVERAGE,
                                                              ' ', ''), '/',
                                                              ''), '-', ''),
                                                           '&', ''), 25))))
                          + '4'
					  WHEN CAST(ISNULL(GROSS_PRM, 0) AS MONEY) = 0 
						   AND  CAST(ISNULL(STATE_TAX, 0) AS MONEY) <> 0
					  THEN 'DT' + CONVERT(VARCHAR(10), DARWIN_TRXID)
                          + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(COVERAGE,
                                                              ' ', ''), '/',
                                                              ''), '-', ''),
                                                           '&', ''), 25))))
                          + '5'
					  WHEN CAST(ISNULL(GROSS_PRM, 0) AS MONEY) = 0 
						   AND  CAST(ISNULL(HANDLING_FEE, 0) AS MONEY) <> 0
					  THEN 'DT' + CONVERT(VARCHAR(10), DARWIN_TRXID)
                          + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(COVERAGE,
                                                              ' ', ''), '/',
                                                              ''), '-', ''),
                                                           '&', ''), 25))))
                          + '7'
                END; 

        IF NOT EXISTS ( SELECT  *
                        FROM    SRC_DRW_DB.sys.stats
                        WHERE   name = 'st_DRG_AR_STG_ACCOUNT_BILL_DRW' )
            BEGIN
                CREATE STATISTICS st_DRG_AR_STG_ACCOUNT_BILL_DRW ON EDW_Staging.dbo.STG_ACCOUNT_BILL_DRW (BILL_ITEM_ID);
            END;


        UPDATE  EDW_Staging.dbo.STG_ACCOUNT_BILL_DRW
        SET     ASLOB = '-9999'
        WHERE   ASLOB = '-999';

-- STEP GET ALL OF THE PAYMENTS THAT HAVE BEEN ALLOCATED TO BILLS
        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'STG_ACCOUNT_PYMT_ALLOCATED_DRW' )
            DROP TABLE EDW_Staging.dbo.STG_ACCOUNT_PYMT_ALLOCATED_DRW;

        SELECT  EDW_PolicyNumber ,
                DIRECT_MSTR_PLCY_BE_ID ,
                PA.PAYMENT_ID ,
                PYMNT.CUSTOMER_ID ,
                PYMNT.PAYMENT_TYPE ,
                SUM(CAST(ISNULL(PYMNT.PAYMENT_AMT, 0) AS MONEY)
                    * ISNULL(BI.PERCENT_OF_TOTAL_PREM, 1)) AS PAYMENT_AMT ,
                SUM(CAST(ISNULL(PA.PAYMENT_APPLIED_AMT, 0) AS MONEY)
                    * ISNULL(BI.PERCENT_OF_TOTAL_PREM, 1)) AS PAYMENT_APPLIED_AMT ,
                LEFT(CONVERT(VARCHAR(10), PAYMENT_ENTERED_DATE, 111), 4) + 'M'
                + SUBSTRING(CONVERT(VARCHAR(10), PAYMENT_ENTERED_DATE, 111), 6,
                            2) + 'D'
                + RIGHT(CONVERT(VARCHAR(10), PAYMENT_ENTERED_DATE, 111), 2) AS EDWEntryDate ,
                PYMNT.PAYMENT_ENTERED_DATE ,
                PYMNT.PAYMENT_APPLIED_BY ,
                PYMNT.LASTUPDATE_DATE ,
                PYMNT.CHK_REF_NUMBER ,
                PYMNT.BANK_ACCT_ID ,
                PYMNT.PAYMENT_DEPOSIT_DATE ,
                SUM(CAST(ISNULL(PYMNT.BOUNCED_PAYMENT_AMT, 0) AS MONEY)
                    * ISNULL(BI.PERCENT_OF_TOTAL_PREM, 1)) AS BOUNCED_PAYMENT_AMT ,
                CAST(PYMNT.NOTES AS VARCHAR(MAX)) AS NOTES ,
                PYMNT.CURRENCY_ID ,
                ISNULL(PYMNT.CURRENCY_ISO_CODE, 'USD') AS CURRENCY_ISO_CODE ,
                PYMNT.EXCHANGE_RATE ,
                SUM(CAST(ISNULL(PYMNT.PAYMENT_AMT_ORIGINAL, 0) AS MONEY)
                    * ISNULL(BI.PERCENT_OF_TOTAL_PREM, 1)) AS PAYMENT_AMT_ORIGINAL ,
                SUM(CAST(ISNULL(PA.PAYMENT_APPLIED_AMT_ORIGINAL, 0) AS MONEY)
                    * ISNULL(BI.PERCENT_OF_TOTAL_PREM, 1)) AS PAYMENT_APPLIED_AMT_ORIGINAL ,
                PYMNT.CURRENCY_ID_SETTLEMENT ,
                ISNULL(PYMNT.CURRENCY_ISO_CODE_SETTLEMENT, 'USD') AS CURRENCY_ISO_CODE_SETTLEMENT ,
                SUM(CAST(ISNULL(PYMNT.PAYMENT_AMT_SETTLEMENT, 0) AS MONEY)
                    * ISNULL(BI.PERCENT_OF_TOTAL_PREM, 1)) AS PAYMENT_AMT_SETTLEMENT ,
                PYMNT.EXCHANGE_RATE_SETTLEMENT ,
                SUM(CAST(ISNULL(PYMNT.TOTAL_FX_AMOUNT, 0) AS MONEY)
                    * ISNULL(BI.PERCENT_OF_TOTAL_PREM, 1)) AS TOTAL_FX_AMOUNT ,
                PA.BILL_ITEM_ID ,
                SUM(CAST(ISNULL(PA.PAYMENT_APPLIED_AMT, 0) AS MONEY)
                    * ISNULL(BI.PERCENT_OF_TOTAL_PREM, 1)) AS PAYMENT_APPLIED_AMT_PA ,
                PA.PAYMENT_APPLIED_DATE ,
                LEFT(CONVERT(VARCHAR(10), PAYMENT_APPLIED_DATE, 111), 4) + 'M'
                + SUBSTRING(CONVERT(VARCHAR(10), PAYMENT_APPLIED_DATE, 111), 6,
                            2) + 'D'
                + RIGHT(CONVERT(VARCHAR(10), PAYMENT_APPLIED_DATE, 111), 2) AS EDWPaymentDate ,
                PA.PAYMENT_APPLIED_BY AS PAYMENT_APPLIED_BY_PA ,
                PA.LASTUPDATE_DATE AS LASTUPDATE_DATE_PA ,
                PA.CREDIT ,
                PA.CREDIT_REASON ,
                PA.CREDIT_DATE ,
                PA.CRDT_REF_CHECK_NUM ,
                PA.REALLOCATED_BILL_ITEM_ID ,
                PA.REFUND ,
                PA.REFUND_REASON ,
                PA.REFUND_DATE ,
                PA.PAYMENT_COMMENT ,
                PA.PAYMENT_APPLIED_ID ,
                ISNULL(PA.WRITE_OFF, 'N') AS WRITE_OFF ,
                PA.WRITE_OFF_DATE ,
                PA.WRITE_OFF_REASON ,
                PA.EXCHANGE_RATE AS EXCHANGE_RATE_PA ,
                SUM(CAST(ISNULL(PA.PAYMENT_APPLIED_AMT_ORIGINAL, 0) AS MONEY)
                    * ISNULL(BI.PERCENT_OF_TOTAL_PREM, 1)) AS PAYMENT_APPLIED_AMT_ORIGINAL_PA ,
                SUM(CAST(ISNULL(PA.FX_AMOUNT, 0) AS MONEY)
                    * ISNULL(BI.PERCENT_OF_TOTAL_PREM, 1)) AS FX_AMOUNT_PA ,
                BI.InceptionDate_EDW ,
                BI.ExpiryDate_EDW ,
                EDWLOBCODE ,
                ASLOB ,
                EDWBrokerCode ,
                EDWAssuredCode ,
                EDWAllocationStatus ,
                BI.CARRIER ,
                BI.BUSINESSUNITCODE ,
                BI.PAYMENT_DUE_DATE ,
                BI.COVERAGE_NAME ,
                BI.TransactionICP ,
                BI.TransactionICPFlag
        INTO    EDW_Staging.dbo.STG_ACCOUNT_PYMT_ALLOCATED_DRW
        FROM    SRC_DRW_DB.dbo.EDW_AR_PAYMENT_APPLIED PA
                LEFT OUTER JOIN SRC_DRW_DB.dbo.EDW_AR_BILL_PAYMENT PYMNT ON PA.PAYMENT_ID = PYMNT.PAYMENT_ID
                LEFT OUTER JOIN EDW_Staging.dbo.STG_ACCOUNT_BILL_DRW BI ON PA.BILL_ITEM_ID = BI.BILL_ITEM_ID
        WHERE   PYMNT.CUSTOMER_ID <> '11431' -- APA Business not included at this point
GROUP BY        EDW_PolicyNumber ,
                DIRECT_MSTR_PLCY_BE_ID ,
                PA.PAYMENT_ID ,
                PYMNT.CUSTOMER_ID ,
                PYMNT.PAYMENT_TYPE ,
                PYMNT.PAYMENT_AMT ,
                PYMNT.PAYMENT_ENTERED_DATE ,
                LEFT(CONVERT(VARCHAR(10), PAYMENT_ENTERED_DATE, 111), 4) + 'M'
                + SUBSTRING(CONVERT(VARCHAR(10), PAYMENT_ENTERED_DATE, 111), 6,
                            2) + 'D'
                + RIGHT(CONVERT(VARCHAR(10), PAYMENT_ENTERED_DATE, 111), 2) ,
                PYMNT.PAYMENT_APPLIED_BY ,
                PYMNT.LASTUPDATE_DATE ,
                PYMNT.CHK_REF_NUMBER ,
                PYMNT.BANK_ACCT_ID ,
                PYMNT.PAYMENT_DEPOSIT_DATE ,
                CAST(PYMNT.NOTES AS VARCHAR(MAX)) ,
                PYMNT.CURRENCY_ID ,
                ISNULL(PYMNT.CURRENCY_ISO_CODE, 'USD') ,
                PYMNT.EXCHANGE_RATE ,
                PYMNT.CURRENCY_ID_SETTLEMENT ,
                ISNULL(PYMNT.CURRENCY_ISO_CODE_SETTLEMENT, 'USD') ,
                PYMNT.EXCHANGE_RATE_SETTLEMENT ,
                PA.BILL_ITEM_ID ,
                PA.PAYMENT_APPLIED_DATE ,
                LEFT(CONVERT(VARCHAR(10), PAYMENT_APPLIED_DATE, 111), 4) + 'M'
                + SUBSTRING(CONVERT(VARCHAR(10), PAYMENT_APPLIED_DATE, 111), 6,
                            2) + 'D'
                + RIGHT(CONVERT(VARCHAR(10), PAYMENT_APPLIED_DATE, 111), 2) ,
                PA.PAYMENT_APPLIED_BY ,
                PA.LASTUPDATE_DATE ,
                PA.CREDIT ,
                PA.CREDIT_REASON ,
                PA.CREDIT_DATE ,
                PA.CRDT_REF_CHECK_NUM ,
                PA.REALLOCATED_BILL_ITEM_ID ,
                PA.REFUND ,
                PA.REFUND_REASON ,
                PA.REFUND_DATE ,
                PA.PAYMENT_COMMENT ,
                PA.PAYMENT_APPLIED_ID ,
                ISNULL(PA.WRITE_OFF, 'N') ,
                PA.WRITE_OFF_DATE ,
                PA.WRITE_OFF_REASON ,
                PA.EXCHANGE_RATE ,
                BI.InceptionDate_EDW ,
                BI.ExpiryDate_EDW ,
                BI.EDWLOBCODE ,
                BI.ASLOB ,
                BI.EDWBrokerCode ,
                BI.EDWAssuredCode ,
                EDWAllocationStatus ,
                BI.CARRIER ,
                BI.BUSINESSUNITCODE ,
                BI.PAYMENT_DUE_DATE ,
                BI.COVERAGE_NAME ,
                BI.TransactionICP ,
                BI.TransactionICPFlag;	
	

-- FIX ALLOCATION STATUTS

--select * from EDW_Staging.dbo.STG_ACCOUNT_PYMT_ALLOCATED_DRW  where edwallocationstatus='Partially Allocated' and payment_applied_amt=0

        UPDATE  EDW_Staging.dbo.STG_ACCOUNT_PYMT_ALLOCATED_DRW
        SET     EDWAllocationStatus = CASE WHEN CAST(ISNULL(T2.TOT_PAY_APPLIED,
                                                            0) AS MONEY) = 0
                                                AND CAST(ISNULL(T2.PAYMENT_AMT,
                                                              0) AS MONEY) <> 0
                                           THEN 'Fully Unallocated'
                                           WHEN CAST(ISNULL(T2.TOT_PAY_APPLIED,
                                                            0) AS MONEY) = CAST(ISNULL(T2.PAYMENT_AMT,
                                                              0) AS MONEY)
                                           THEN 'Fully Allocated'
                                           ELSE 'Partially Allocated'
                                      END
        FROM    EDW_Staging.dbo.STG_ACCOUNT_PYMT_ALLOCATED_DRW T1
                INNER JOIN ( SELECT PAYMENT.PAYMENT_ID ,
                                    ISNULL(PAYMENT_AMT, 0) AS PAYMENT_AMT ,
                                    ISNULL(Total_Applied.PAYMENT_APPLIED_AMT,
                                           0) AS TOT_PAY_APPLIED
                             FROM   SRC_DRW_DB.dbo.EDW_AR_BILL_PAYMENT PAYMENT
                                    LEFT OUTER JOIN ( SELECT  PAYMENT_ID ,
                                                              SUM(CAST(PAYMENT_APPLIED_AMT AS MONEY)) AS PAYMENT_APPLIED_AMT
                                                      FROM    SRC_DRW_DB.dbo.EDW_AR_PAYMENT_APPLIED
                                                      GROUP BY PAYMENT_ID
                                                    ) Total_Applied ON PAYMENT.PAYMENT_ID = Total_Applied.PAYMENT_ID
                           ) T2 ON T1.PAYMENT_ID = T2.PAYMENT_ID;
						
-- STEP GET ALL OF THE PAYMENTS THAT ARE UNALLOCATED
        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'STG_ACCOUNT_PYMT_UNALLOCATED_DRW' )
            DROP TABLE EDW_Staging.dbo.STG_ACCOUNT_PYMT_UNALLOCATED_DRW;  

        SELECT  PAYMENT_ID ,
                CSTMR.CUSTOMER_ID ,
                PAYMENT_TYPE ,
                CAST(ISNULL(PAYMENT_AMT, 0) AS MONEY) AS PAYMENT_AMT ,
                CAST(ISNULL(PAYMENT_APPLIED_AMT, 0) AS MONEY) AS PAYMENT_APPLIED_AMT ,
                LEFT(CONVERT(VARCHAR(10), PAYMENT_ENTERED_DATE, 111), 4) + 'M'
                + SUBSTRING(CONVERT(VARCHAR(10), PAYMENT_ENTERED_DATE, 111), 6,
                            2) + 'D'
                + RIGHT(CONVERT(VARCHAR(10), PAYMENT_ENTERED_DATE, 111), 2) AS PAYMENT_ENTERED_DATE ,
                PAYMENT_APPLIED_BY ,
                CSTMR.LASTUPDATE_DATE ,
                CHK_REF_NUMBER ,
                PYMNT.BANK_ACCT_ID ,
                CASE WHEN BANK.BANK_ACCT_NAME = 'AWNAC' THEN 'NUIC'
                     WHEN BANK.BANK_ACCT_NAME = 'AWSLIC' THEN 'DSI'
                     WHEN BANK.BANK_ACCT_NAME = 'AWSIC' THEN 'DNA'
                     WHEN BANK.BANK_ACCT_NAME LIKE '%LONDON%' THEN 'AWAE'
                     ELSE BANK.BANK_ACCT_NAME
                END AS BANK_ACCT_NAME ,
                PAYMENT_DEPOSIT_DATE ,
                CAST(ISNULL(BOUNCED_PAYMENT_AMT, 0) AS MONEY) AS BOUNCED_PAYMENT_AMT ,
                CAST(NOTES AS VARCHAR(255)) AS NOTES ,
                CURRENCY_ID ,
                ISNULL(CURRENCY_ISO_CODE, 'USD') AS CURRENCY_ISO_CODE ,
                CAST(EXCHANGE_RATE AS FLOAT) AS EXCHANGE_RATE ,
                CAST(ISNULL(PAYMENT_AMT_ORIGINAL, 0) AS MONEY) AS PAYMENT_AMT_ORIGINAL ,
                CAST(ISNULL(PAYMENT_APPLIED_AMT_ORIGINAL, 0) AS MONEY) AS PAYMENT_APPLIED_AMT_ORIGINAL ,
                CURRENCY_ID_SETTLEMENT ,
                ISNULL(CURRENCY_ISO_CODE_SETTLEMENT, 'USD') AS CURRENCY_ISO_CODE_SETTLEMENT ,
                CAST(ISNULL(PAYMENT_AMT_SETTLEMENT, 0) AS MONEY) AS PAYMENT_AMT_SETTLEMENT ,
                CAST(EXCHANGE_RATE_SETTLEMENT AS FLOAT) AS EXCHANGE_RATE_SETTLEMENT ,
                CAST(ISNULL(TOTAL_FX_AMOUNT, 0) AS MONEY) AS TOTAL_FX_AMOUNT ,
                CAST('DRP' + CAST(CSTMR.CUSTOMER_PRODID AS VARCHAR(20)) AS VARCHAR(25)) AS EDWBrokerCode ,
                '1900M01D01' AS ACC_FROM_TO_DATE_EMPTY ,
                CASE WHEN CAST(ISNULL(PAYMENT_AMT, 0) AS MONEY)
                          - CAST(ISNULL(PAYMENT_APPLIED_AMT, 0) AS MONEY) = 0
                     THEN 'Fully Allocated'
                     WHEN CAST(ISNULL(PAYMENT_AMT, 0) AS MONEY) <> 0
                          AND CAST(ISNULL(PAYMENT_APPLIED_AMT, 0) AS MONEY) <> 0
                     THEN 'Partially Allocated'
                     WHEN CAST(ISNULL(PAYMENT_AMT, 0) AS MONEY) <> 0
                          AND CAST(ISNULL(PAYMENT_APPLIED_AMT, 0) AS MONEY) = 0
                     THEN 'Fully Unallocated'
                     ELSE 'Fully Unallocated'
                END AS EDWAllocationStatus
        INTO    EDW_Staging.dbo.STG_ACCOUNT_PYMT_UNALLOCATED_DRW
        FROM    SRC_DRW_DB.dbo.EDW_AR_BILL_PAYMENT PYMNT
                LEFT OUTER JOIN SRC_DRW_DB.dbo.EDW_AR_CUSTOMER CSTMR ON PYMNT.CUSTOMER_ID = CSTMR.CUSTOMER_ID
                LEFT OUTER JOIN SRC_DRW_DB.dbo.EDW_AR_BANK_ACCOUNT BANK ON PYMNT.BANK_ACCT_ID = BANK.BANK_ACCT_ID--	LEFT OUTER JOIN
        WHERE   PAYMENT_ID IN (
                SELECT  PAYMENT.PAYMENT_ID
                FROM    SRC_DRW_DB.dbo.EDW_AR_BILL_PAYMENT PAYMENT
                        LEFT OUTER JOIN ( SELECT    PAYMENT_ID ,
                                                    SUM(CAST(PAYMENT_APPLIED_AMT AS MONEY)) AS PAYMENT_APPLIED_AMT
                                          FROM      SRC_DRW_DB.dbo.EDW_AR_PAYMENT_APPLIED
                                          GROUP BY  PAYMENT_ID
                                        ) Total_Applied ON PAYMENT.PAYMENT_ID = Total_Applied.PAYMENT_ID
                WHERE   ISNULL(CAST(PAYMENT.PAYMENT_AMT AS MONEY), 0) <> ISNULL(CAST(Total_Applied.PAYMENT_APPLIED_AMT AS MONEY),
                                                              0) )
                AND PYMNT.CUSTOMER_ID <> '11431'; -- APA Business not included at this point

-- POPULATE ATT_ACCT_MSTR_EDW FOR DRAGON AR	
-- Need two passes to load 'brokers' as reinsurers so that the Aged report logic will work properly
-- Exclude the be_id(s) loaded by the edw2 build

        DELETE  EDW_PREPROD.dbo.MAP_ACCT_MSTR_EDW 
        WHERE   BE_ID NOT LIKE 'RI%'
				AND BE_ID NOT IN (SELECT old_be_id FROM EDW_PREPROD.cognos.att_acct_mstr WHERE 'P' + CAST(be_id AS VARCHAR(10)) = old_be_id AND end_date = '9999-12-31')

        INSERT  INTO EDW_PREPROD.dbo.MAP_ACCT_MSTR_EDW
                ( BE_ID ,
                  START_DATE ,
                  END_DATE ,
                  ACCT_BRCH ,
                  ACCT_BRCH_NAME ,
                  ACCT_BRCH_CD ,
                  MJR_AC_TYPE ,
                  MJR_AC_TYPE_NAME ,
                  MJR_AC_TYPE_CD ,
                  MNR_AC_TYPE ,
                  MNR_AC_TYPE_NAME ,
                  MNR_AC_TYPE_CD ,
                  ACCT_MSTR ,
                  ACCT_MSTR_NAME ,
                  ACCT_MSTR_CD ,
                  SUB_ACCT_CD ,
                  ACCT_CD
                )
                SELECT  BE_ID ,
                        START_DATE ,
                        END_DATE ,
                        ACCT_BRCH ,
                        ACCT_BRCH_NAME ,
                        ACCT_BRCH_CD ,
                        MJR_AC_TYPE ,
                        MJR_AC_TYPE_NAME ,
                        MJR_AC_TYPE_CD ,
                        MNR_AC_TYPE ,
                        MNR_AC_TYPE_NAME ,
                        MNR_AC_TYPE_CD ,
                        ACCT_MSTR ,
                        ACCT_MSTR_NAME ,
                        ACCT_MSTR_CD ,
                        SUB_ACCT_CD ,
                        ACCT_CD
                FROM    EDW_PREPROD.dbo.MAP_ACCT_MSTR
                WHERE   END_DATE = '9999-12-31';

        INSERT  INTO EDW_PREPROD.dbo.MAP_ACCT_MSTR_EDW
                ( BE_ID ,
                  START_DATE ,
                  END_DATE ,
                  ACCT_BRCH ,
                  ACCT_BRCH_NAME ,
                  ACCT_BRCH_CD ,
                  MJR_AC_TYPE ,
                  MJR_AC_TYPE_NAME ,
                  MJR_AC_TYPE_CD ,
                  MNR_AC_TYPE ,
                  MNR_AC_TYPE_NAME ,
                  MNR_AC_TYPE_CD ,
                  ACCT_MSTR ,
                  ACCT_MSTR_NAME ,
                  ACCT_MSTR_CD ,
                  SUB_ACCT_CD ,
                  ACCT_CD
                )
                SELECT  'D' + CAST(CUSTOMER_ID AS VARCHAR(8)) AS BE_ID ,
                        '1753-01-01' AS [START_DATE] ,
                        '9999-12-31' AS END_DATE ,
                        '19707471' AS ACCT_BRCH ,
                        'Uncoded' AS ACCT_BRCH_NAME ,
                        '-9999' AS ACCT_BRCH_CD ,
                        CAST('7203793' AS VARCHAR(10)) AS [MJR_AC_TYPE] ,
                        CAST('Balance Sheet' AS VARCHAR(255)) AS [MJR_AC_TYPE_NAME] ,
                        CAST('B/S' AS VARCHAR(255)) AS [MJR_AC_TYPE_CD] ,
                        CASE WHEN CUSTOMER_TYPE = 'Producer' THEN '7203836'
                             WHEN CUSTOMER_TYPE = 'Insured' THEN '7203828'
                             WHEN CUSTOMER_TYPE = 'Insured/Broker'
                             THEN '7203836'
                             ELSE '7203824' -- uncoded	
                        END AS MNR_AC_TYPE , -- 
                        CASE WHEN CUSTOMER_TYPE = 'Producer'
                             THEN 'Broker/Intermediary'
                             WHEN CUSTOMER_TYPE = 'Insured' THEN 'Assured'
                             WHEN CUSTOMER_TYPE = 'Insured/Broker'
                             THEN 'Broker/Intermediary'
                             ELSE 'Uncoded' -- uncoded	
                        END AS MNR_AC_TYPE_NAME ,
                        CASE WHEN CUSTOMER_TYPE = 'Producer' THEN 'BRK'
                             WHEN CUSTOMER_TYPE = 'Insured' THEN 'ASD'
                             WHEN CUSTOMER_TYPE = 'Insured/Broker' THEN 'BRK'
                             ELSE '-9999' -- uncoded	
                        END AS MNR_AC_TYPE_CD ,
                        'D' + CAST(CUSTOMER_ID AS VARCHAR(8)) AS ACCT_MSTR ,  -- May have to load twice, 
                        CUSTOMER_ENTITY_NAME AS ACCT_MSTR_NAME ,
                        'D' + CAST(CUSTOMER_ID AS VARCHAR(8)) AS ACCT_MSTR_CD ,
                        '-9999' AS SUB_ACCT_CD ,
                        'D' + CAST(CUSTOMER_ID AS VARCHAR(8)) AS ACCT_CD
                FROM    SRC_DRW_DB.dbo.EDW_AR_CUSTOMER;


        INSERT  INTO EDW_PREPROD.dbo.MAP_ACCT_MSTR_EDW -- select top 10 * from EDW_PREPROD.dbo.MAP_ACCT_MSTR_EDW
                ( BE_ID ,
                  START_DATE ,
                  END_DATE ,
                  ACCT_BRCH ,
                  ACCT_BRCH_NAME ,
                  ACCT_BRCH_CD ,
                  MJR_AC_TYPE ,
                  MJR_AC_TYPE_NAME ,
                  MJR_AC_TYPE_CD ,
                  MNR_AC_TYPE ,
                  MNR_AC_TYPE_NAME ,
                  MNR_AC_TYPE_CD ,
                  ACCT_MSTR ,
                  ACCT_MSTR_NAME ,
                  ACCT_MSTR_CD ,
                  SUB_ACCT_CD ,
                  ACCT_CD
                )
                SELECT  'D' + CAST(CUSTOMER_ID AS VARCHAR(8)) + 'BR' AS BE_ID ,
                        '1753-01-01' AS [START_DATE] ,
                        '9999-12-31' AS END_DATE ,
                        '19707471' AS ACCT_BRCH ,
                        'Uncoded' AS ACCT_BRCH_NAME ,
                        '-9999' AS ACCT_BRCH_CD ,
                        CAST('7203793' AS VARCHAR(10)) AS [MJR_AC_TYPE] ,
                        CAST('Balance Sheet' AS VARCHAR(255)) AS [MJR_AC_TYPE_NAME] ,
                        CAST('B/S' AS VARCHAR(255)) AS [MJR_AC_TYPE_CD] ,
                        CAST('7203864' AS VARCHAR(10)) AS [MNR_AC_TYPE] ,
                        CAST('Reinsurer' AS VARCHAR(255)) AS [MNR_AC_TYPE_NAME] ,
                        CAST('DGAR' AS VARCHAR(255)) AS [MNR_AC_TYPE_CD] ,
                        'D' + CAST(CUSTOMER_ID AS VARCHAR(8)) AS ACCT_MSTR ,  -- May have to load twice, 
                        CUSTOMER_ENTITY_NAME AS ACCT_MSTR_NAME ,
                        'D' + CAST(CUSTOMER_ID AS VARCHAR(8)) AS ACCT_MSTR_CD ,
                        '-9999' AS SUB_ACCT_CD ,
                        'D' + CAST(CUSTOMER_ID AS VARCHAR(8)) AS ACCT_CD
                FROM    SRC_DRW_DB.dbo.EDW_AR_CUSTOMER;



-- PASS 1 
-- PREMIUM RECORDS ONLY
        TRUNCATE TABLE EDW_Staging.dbo.TDS_ACCOUNT_DRW;

        INSERT  INTO EDW_Staging.dbo.TDS_ACCOUNT_DRW
                ( CEDED_MSTR_PLCY_OID ,
                  DIRECT_MSTR_PLCY_OID ,
                  ACCT_MSTR_OID ,
                  ACCOUNTED_FROM_DAY__OID ,
                  ACCOUNTED_TO_DAY__OID ,
                  ACCOUNTING_DAY__OID ,
                  ACCOUNTING_PERIOD_MONTH__ ,
                  ALLOC_STATUS_OID ,
                  ENTRY_DATE_DAY__OID ,
                  GROSS_RI_OID ,
                  JRNL_OID ,
                  ORIG_ORIG_CURR_OID ,
                  PART_OID ,
                  REPORTING_DAY__OID ,
                  TRANSACTION_DATE_DAY__OID ,
                  SETTLEMENT_ORIG_CURR_OID ,
                  PAYEE_OID ,
                  TXN_ORIGIN_OID ,
                  TXN_TYPE_OID ,
                  TRANSACTION_ASSURED_OID ,
                  TXN_BRCH_OID ,
                  TRANSACTION_BROKER_OID ,
                  TRANSACTION_INSURER_OID ,
                  NARRATIVE_OID ,
                  TRANSACTION_LOB_OID ,
                  TRANSACTION_ASLOB_OID ,
                  PREALLOCATION_GROUP_OID ,
                  TRANSACTION_DATE ,
                  TRANSACTION_REFERENCE ,
                  TRANS_REF1 ,
                  TRANS_REF2 ,
                  AuditNbr ,
                  StatsLedgerSeq ,
                  StatsHeaderSeq ,
                  StatsPostingSeq ,
                  SettlementDue_DT ,
                  TransDesc ,
                  WRITE_OFF_AMT_USD ,
                  CLSD_AMT_ORIG ,
                  CLSD_AMT_USD ,
                  SETTLE_EXC_DIFF_USD ,
                  TOT_ALLOC_AMT_ORIG ,
                  TOT_ALLOC_AMT_USD ,
                  TOT_UNALLOCATED_ORIG ,
                  TOT_UNALLOCATED_USD ,
                  WRITE_OFF_AMT_ORIG ,
                  WRITEOFFAMTSETT ,
                  BANK_ACCT_DESC ,
                  CLSD_AMT_SETT ,
                  SETTLE_EXC_DIFF_SETT ,
                  POLICY_SOURCE ,
                  TRANSACTIONICP ,
                  TRANSACTIONICPFLAG
	            )
        SELECT  '9033237' AS CEDED_MSTR_PLCY_OID ,  -- This will be handled by Procede as per Carolyn Donaldson
                CAST(DIRECT_MSTR_PLCY_BE_ID AS VARCHAR(100)) AS DIRECT_MSTR_PLCY_OID , -- Policy Link if it exists or uncoded if not
                'D' + CAST(CUSTOMER_ID AS VARCHAR(8)) AS ACCT_MSTR_OID ,
                MT_ACC_FROM.BE_ID AS ACCOUNTED_FROM_DAY__OID ,
                MT_ACC_TO.BE_ID AS ACCOUNTED_TO_DAY__OID ,
                CAST(MT_ACC_PERIOD.BE_ID AS VARCHAR(10)) AS ACCOUNTING_DAY__OID ,
                CAST(MT_ACC_PERIOD.MONTH_ AS VARCHAR(10)) AS ACCOUNTING_PERIOD_MONTH__ ,
                ALLOC.OLD_BE_ID AS ALLOC_STATUS_OID ,	 
                MT_ENTRY_DATE.BE_ID AS ENTRY_DATE_DAY__OID ,
                CAST('486622' AS VARCHAR(25)) AS GROSS_RI_OID , -- GROSS
                CAST('486656' AS VARCHAR(25)) AS JRNL_OID ,			 -- PREM
                ORIG_CUR.BE_ID AS ORIG_ORIG_CURR_OID ,
                CAST('7061534' AS VARCHAR(25)) AS PART_OID ,			-- Participant information will come from Procede
                MT_ACC_PERIOD.BE_ID AS REPORTING_DAY__OID ,
                MT_ENTRY_DATE.BE_ID AS TRANSACTION_DATE_DAY__OID ,
                CAST('7064814' AS VARCHAR(25)) AS SETTLEMENT_ORIG_CURR_OID , -- Uncoded for bills as this only applies to PAYMENTS
                BRKR.BE_ID AS PAYEE_OID ,			-- 
                CAST('7203932' AS VARCHAR(50)) AS TXN_ORIGIN_OID , -- **** DOUBLE CHECK THIS WITH SOMEBODY
                CAST('7061412' AS VARCHAR(50)) AS TXN_TYPE_OID , --PREM
                ASRD.BE_ID AS TRANSACTION_ASSURED_OID ,
                BRCH.BE_ID AS TXN_BRCH_OID ,
                BRKR.BE_ID AS TRANSACTION_BROKER_OID ,
                INSRD.BE_ID AS TRANSACTION_INSURER_OID ,
                '24010831' AS NARRATIVE_OID ,		-- Uncoded
                LOB.BE_ID AS TRANSACTION_LOB_OID ,	-- Get from TRX table?
                ASLOB.BE_ID AS TRANSACTION_ASLOB_OID ,
                '27907336' AS PREALLOCATION_GROUP_OID , --Uncoded
                GETDATE() AS TRANSACTION_DATE ,  -- Internal system transaction date for Kalido
                CAST('Bill Item Transaction' AS VARCHAR(100)) AS TRANSACTION_REFERENCE ,
                CAST(EDW_PolicyNumber AS VARCHAR(255)) AS TRANS_REF1 ,
                CAST(BILL_ITEM_ID + '-' + CUSTOMER_ID AS VARCHAR(255)) TRANS_REF2 ,
                CAST(AuditNumber AS VARCHAR(15)) AS AuditNbr ,
                CAST('DABR' + CAST(BILL_ITEM_ID AS VARCHAR(10)) AS VARCHAR(50)) AS StatsLedgerSeq ,			-- Create Dragon version
                CAST('DABR' + CAST(BILL_ITEM_ID AS VARCHAR(10)) AS VARCHAR(50)) AS StatsHeaderSeq ,			-- Create Dragon version
                CAST('DABR' + CAST(BILL_ITEM_ID AS VARCHAR(10)) AS VARCHAR(50)) AS StatsPostingSeq ,		-- Create Dragon version
                PAYMENT_DUE_DATE AS SettlementDue_DT ,
                LEFT(COVERAGE_NAME, 255) AS TransDesc ,
                CAST(0 AS MONEY) AS WRITE_OFF_AMT_USD ,
                NET_DUE_AMT_ORIG AS CLSD_AMT_ORIG ,
                NET_DUE_AMT AS CLSD_AMT_USD ,
                CAST(0 AS MONEY) AS SETTLE_EXC_DIFF_USD ,
                TOT_PAYMENTS_APPLIED_AMT_ORIG AS TOT_ALLOC_AMT_ORIG ,
                TOT_PAYMENTS_APPLIED_AMT AS TOT_ALLOC_AMT_USD ,
                NET_DUE_AMT_ORIG - TOT_PAYMENTS_APPLIED_AMT_ORIG AS TOT_UNALLOCATED_ORIG ,
                NET_DUE_AMT - TOT_PAYMENTS_APPLIED_AMT AS TOT_UNALLOCATED_USD ,
                CAST(0 AS MONEY) AS WRITE_OFF_AMT_ORIG ,
                CAST(0 AS MONEY) AS WRITEOFFAMTSETT ,
                'Uncoded' AS BANK_ACCT_DESC ,
                CAST(NET_DUE_AMT AS MONEY) AS CLSD_AMT_SETT ,
                CAST(0 AS MONEY) AS SETTLE_EXC_DIFF_SETT ,
                'DRAGON' AS POLICY_SOURCE ,		-- DRAGON
                CAST(TransactionICP AS MONEY) AS TRANSACTIONICP ,		-- Will have to apply logic
                CAST(TransactionICPFlag AS VARCHAR(10)) AS TRANSACTIONICPFLAG	-- Gross
        FROM    EDW_Staging.dbo.STG_ACCOUNT_BILL_DRW T1
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_ACC_PERIOD ON T1.EDW_ACCOUNTING_DATE = MT_ACC_PERIOD.DAY_CODE COLLATE DATABASE_DEFAULT
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_ENTRY_DATE ON T1.EDW_ENTRY_DATE = MT_ENTRY_DATE.DAY_CODE  COLLATE DATABASE_DEFAULT
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_ACC_FROM ON T1.InceptionDate_EDW = MT_ACC_FROM.DAY_CODE COLLATE DATABASE_DEFAULT
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_ACC_TO ON T1.ExpiryDate_EDW = MT_ACC_TO.DAY_CODE COLLATE DATABASE_DEFAULT
                INNER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH BRCH ON T1.BUSINESSUNITCODE = BRCH.TXN_BRCH_CD COLLATE DATABASE_DEFAULT
                                                              AND BRCH.END_DATE = '9999-12-31'
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW INSRD ON T1.CARRIER = INSRD.TRANSACTION_INSURER_CODE COLLATE DATABASE_DEFAULT
                                                              AND INSRD.END_DATE = '9999-12-31'
                INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORIG_CUR ON T1.CURRENCY_ISO_CODE = ORIG_CUR.OLD_ORIG_CURR_CD COLLATE DATABASE_DEFAULT
                                                              AND ORIG_CUR.END_DATE = '9999-12-31'
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW LOB ON T1.EDWLOBCODE = LOB.TRANSACTION_LINE_OF_BUSIN COLLATE DATABASE_DEFAULT
                                                              AND LOB.END_DATE = '9999-12-31'
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW ASLOB ON T1.ASLOB = ASLOB.TRANSACTION_ASLOB_CODE COLLATE DATABASE_DEFAULT
                                                              AND ASLOB.END_DATE = '9999-12-31'
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_BROKER_EDW BRKR ON T1.EDWBrokerCode = BRKR.TRANSACTION_BROKER_CODE COLLATE DATABASE_DEFAULT
                                                              AND BRKR.END_DATE = '9999-12-31'
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED_EDW ASRD ON T1.EDWAssuredCode = ASRD.TRANSACTION_ASSURED_CODE COLLATE DATABASE_DEFAULT
                                                              AND ASRD.END_DATE = '9999-12-31'
                INNER JOIN EDW_PREPROD.cognos.ATT_ALLOC_STATUS ALLOC ON T1.EDWAllocationStatus = ALLOC.BE_NAME COLLATE DATABASE_DEFAULT
                                                              AND ALLOC.END_DATE = '9999-12-31'	
		-- TEMP JOIN TO ONLY INCLUDE SME C7 Policies
                INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON T1.DIRECT_MSTR_PLCY_BE_ID = POL.BE_ID	COLLATE DATABASE_DEFAULT
                                                              AND ( POL.PLCY_PROD_DEPT_CD = 'C7'
                                                              OR POL.RISK_LOC_CTRY_NAME = 'CANADA'
                                                              )
                                                              AND POL.BE_ID LIKE 'D%';
				
-- NOW ENTER THE PAYMENT INFORMATION
        INSERT  INTO EDW_Staging.dbo.TDS_ACCOUNT_DRW
                ( CEDED_MSTR_PLCY_OID ,
                  DIRECT_MSTR_PLCY_OID ,
                  ACCT_MSTR_OID ,
                  ACCOUNTED_FROM_DAY__OID ,
                  ACCOUNTED_TO_DAY__OID ,
                  ACCOUNTING_DAY__OID ,
                  ACCOUNTING_PERIOD_MONTH__ ,
                  ALLOC_STATUS_OID ,
                  ENTRY_DATE_DAY__OID ,
                  GROSS_RI_OID ,
                  JRNL_OID ,
                  ORIG_ORIG_CURR_OID ,
                  PART_OID ,
                  REPORTING_DAY__OID ,
                  TRANSACTION_DATE_DAY__OID ,
                  SETTLEMENT_ORIG_CURR_OID ,
                  PAYEE_OID ,
                  TXN_ORIGIN_OID ,
                  TXN_TYPE_OID ,
                  TRANSACTION_ASSURED_OID ,
                  TXN_BRCH_OID ,
                  TRANSACTION_BROKER_OID ,
                  TRANSACTION_INSURER_OID ,
                  NARRATIVE_OID ,
                  TRANSACTION_LOB_OID ,
                  TRANSACTION_ASLOB_OID ,
                  PREALLOCATION_GROUP_OID ,
                  TRANSACTION_DATE ,
                  TRANSACTION_REFERENCE ,
                  TRANS_REF1 ,
                  TRANS_REF2 ,
                  AuditNbr ,
                  StatsLedgerSeq ,
                  StatsHeaderSeq ,
                  StatsPostingSeq ,
                  SettlementDue_DT ,
                  TransDesc ,
                  WRITE_OFF_AMT_USD ,
                  CLSD_AMT_ORIG ,
                  CLSD_AMT_USD ,
                  SETTLE_EXC_DIFF_USD ,
                  TOT_ALLOC_AMT_ORIG ,
                  TOT_ALLOC_AMT_USD ,
                  TOT_UNALLOCATED_ORIG ,
                  TOT_UNALLOCATED_USD ,
                  WRITE_OFF_AMT_ORIG ,
                  WRITEOFFAMTSETT ,
                  BANK_ACCT_DESC ,
                  CLSD_AMT_SETT ,
                  SETTLE_EXC_DIFF_SETT ,
                  POLICY_SOURCE ,
                  TRANSACTIONICP ,
                  TRANSACTIONICPFLAG
	            )
                SELECT  '9033237' AS CEDED_MSTR_PLCY_OID ,  -- This will be handled by Procede as per Carolyn Donaldson
                        DIRECT_MSTR_PLCY_BE_ID AS DIRECT_MSTR_PLCY_OID , -- Policy Link if it exists or uncoded if not
                        'D' + CAST(CUSTOMER_ID AS VARCHAR(8)) AS ACCT_MSTR_OID ,
                        MT_ACC_FROM.BE_ID AS ACCOUNTED_FROM_DAY__OID ,
                        MT_ACC_TO.BE_ID AS ACCOUNTED_TO_DAY__OID ,
                        MT_ACC_PERIOD.BE_ID AS ACCOUNTING_DAY__OID ,
                        MT_ACC_PERIOD.MONTH_ AS ACCOUNTING_PERIOD_MONTH__ ,
                        ALLOC.OLD_BE_ID AS ALLOC_STATUS_OID ,	 
                        MT_ENTRY_DATE.BE_ID AS ENTRY_DATE_DAY__OID ,
                        '486622' AS GROSS_RI_OID , -- GROSS
                        '7061338' AS JRNL_OID ,			 -- CASH
                        ORIG_CUR.BE_ID AS ORIG_ORIG_CURR_OID ,
                        '7061534' AS PART_OID ,			-- Participant information will come from Procede
                        MT_ACC_PERIOD.BE_ID AS REPORTING_DAY__OID ,
                        MT_ENTRY_DATE.BE_ID AS TRANSACTION_DATE_DAY__OID ,
                        SETT_CUR.BE_ID AS SETTLEMENT_ORIG_CURR_OID , -- Uncoded for bills as this only applies to PAYMENTS
                        '7065194' AS PAYEE_OID ,			-- 
                        '7203932' AS TXN_ORIGIN_OID , -- **** DOUBLE CHECK THIS WITH SOMEBODY
                        CASE WHEN REFUND IS NULL THEN '7061396' /*CSH*/
                             ELSE '7061420' /*RET*/
                        END AS TXN_TYPE_OID , --NEED TO CHECK LOGIC
                        ASRD.BE_ID AS TRANSACTION_ASSURED_OID ,
                        BRCH.BE_ID AS TXN_BRCH_OID ,
                        BRKR.BE_ID AS TRANSACTION_BROKER_OID ,
                        INSRD.BE_ID AS TRANSACTION_INSURER_OID ,
                        '24010831' AS NARRATIVE_OID ,		-- Uncoded
                        LOB.BE_ID AS TRANSACTION_LOB_OID ,	-- From TRX table
                        ASLOB.BE_ID AS TRANSACTION_ASLOB_OID ,
                        '27907336' AS PREALLOCATION_GROUP_OID , --Uncoded
                        GETDATE() AS TRANSACTION_DATE ,  -- Internal system transaction date for Kalido
                        'Payment Transaction - '
                        + CAST(PAYMENT_APPLIED_ID AS VARCHAR(25)) AS TRANSACTION_REFERENCE ,
                        EDW_PolicyNumber AS TRANS_REF1 ,
                        BILL_ITEM_ID + '-' + CUSTOMER_ID AS TRANS_REF2 ,
                        'DAPR' + CAST(PAYMENT_APPLIED_ID AS VARCHAR(10)) AS AuditNbr ,			-- Create Dragon version
                        'DAPR' + CAST(PAYMENT_APPLIED_ID AS VARCHAR(10)) AS StatsLedgerSeq ,			-- Create Dragon version
                        'DAPR' + CAST(PAYMENT_APPLIED_ID AS VARCHAR(10)) AS StatsHeaderSeq ,			-- Create Dragon version
                        'DAPR' + CAST(PAYMENT_APPLIED_ID AS VARCHAR(10)) AS StatsPostingSeq ,		-- Create Dragon version
                        PAYMENT_DUE_DATE AS SettlementDue_DT ,
                        LEFT(COVERAGE_NAME, 255) AS TransDesc ,
                        0 AS WRITE_OFF_AMT_USD ,
                        PAYMENT_APPLIED_AMT_ORIGINAL * -1 AS CLSD_AMT_ORIG ,
                        PAYMENT_APPLIED_AMT * -1 AS CLSD_AMT_USD ,
                        ISNULL(FX_AMOUNT_PA, 0) AS SETTLE_EXC_DIFF_USD ,
                        PAYMENT_APPLIED_AMT_ORIGINAL * -1 AS TOT_ALLOC_AMT_ORIG , 
--	0 as TOT_ALLOC_AMT_ORIG,
                        PAYMENT_APPLIED_AMT * -1 AS TOT_ALLOC_AMT_USD , 
--	0 as TOT_ALLOC_AMT_USD,
                        PAYMENT_AMT_ORIGINAL - PAYMENT_APPLIED_AMT_ORIGINAL AS TOT_UNALLOCATED_ORIG , 
--	0 as TOT_UNALLOCATED_ORIG, 
                        PAYMENT_AMT - PAYMENT_APPLIED_AMT AS TOT_UNALLOCATED_USD , 
--	0 as TOT_UNALLOCATED_USD, 
                        0 AS WRITE_OFF_AMT_ORIG ,
                        0 AS WRITEOFFAMTSETT ,
                        'Uncoded' AS BANK_ACCT_DESC ,
                        0 AS CLSD_AMT_SETT ,
                        ISNULL(FX_AMOUNT_PA, 0) AS SETTLE_EXC_DIFF_SETT ,
                        'DRAGON' AS POLICY_SOURCE ,		-- DRAGON
                        NULL AS TRANSACTIONICP ,		-- Will have to apply logic
                        NULL AS TRANSACTIONICPFLAG	-- Gross
--select top 10 *
                FROM    EDW_Staging.dbo.STG_ACCOUNT_PYMT_ALLOCATED_DRW T1
                        INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_ACC_PERIOD ON T1.EDWPaymentDate = MT_ACC_PERIOD.DAY_CODE COLLATE DATABASE_DEFAULT
                        INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_ENTRY_DATE ON T1.EDWEntryDate = MT_ENTRY_DATE.DAY_CODE  COLLATE DATABASE_DEFAULT
                        INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_ACC_FROM ON T1.InceptionDate_EDW = MT_ACC_FROM.DAY_CODE COLLATE DATABASE_DEFAULT
                        INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_ACC_TO ON T1.ExpiryDate_EDW = MT_ACC_TO.DAY_CODE COLLATE DATABASE_DEFAULT
                        INNER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH BRCH ON T1.BUSINESSUNITCODE = BRCH.TXN_BRCH_CD COLLATE DATABASE_DEFAULT
                                                              AND BRCH.END_DATE = '9999-12-31'
                        INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW INSRD ON T1.CARRIER = INSRD.TRANSACTION_INSURER_CODE COLLATE DATABASE_DEFAULT
                                                              AND INSRD.END_DATE = '9999-12-31'
                        INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY ORIG_CUR ON T1.CURRENCY_ISO_CODE = ORIG_CUR.OLD_ORIG_CURR_CD COLLATE DATABASE_DEFAULT
                                                              AND ORIG_CUR.END_DATE = '9999-12-31'
                        INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY SETT_CUR ON T1.CURRENCY_ISO_CODE_SETTLEMENT = SETT_CUR.OLD_ORIG_CURR_CD COLLATE DATABASE_DEFAULT
                                                              AND SETT_CUR.END_DATE = '9999-12-31'
                        INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW LOB ON T1.EDWLOBCODE = LOB.TRANSACTION_LINE_OF_BUSIN COLLATE DATABASE_DEFAULT
                                                              AND LOB.END_DATE = '9999-12-31'
                        INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW ASLOB ON T1.ASLOB = ASLOB.TRANSACTION_ASLOB_CODE COLLATE DATABASE_DEFAULT
                                                              AND ASLOB.END_DATE = '9999-12-31'
                        INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_BROKER_EDW BRKR ON T1.EDWBrokerCode = BRKR.TRANSACTION_BROKER_CODE COLLATE DATABASE_DEFAULT
                                                              AND BRKR.END_DATE = '9999-12-31'
                        INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED_EDW ASRD ON T1.EDWAssuredCode = ASRD.TRANSACTION_ASSURED_CODE COLLATE DATABASE_DEFAULT
                                                              AND ASRD.END_DATE = '9999-12-31'
                        INNER JOIN EDW_PREPROD.cognos.ATT_ALLOC_STATUS ALLOC ON T1.EDWAllocationStatus = ALLOC.BE_NAME COLLATE DATABASE_DEFAULT
                                                              AND ALLOC.END_DATE = '9999-12-31'			
		-- TEMP JOIN TO ONLY INCLUDE SME C7 Policies
                        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON T1.DIRECT_MSTR_PLCY_BE_ID = POL.BE_ID	COLLATE DATABASE_DEFAULT
                                                              AND ( POL.PLCY_PROD_DEPT_CD = 'C7'
                                                              OR POL.RISK_LOC_CTRY_NAME = 'CANADA'
                                                              )
                                                              AND POL.BE_ID LIKE 'D%';
        
        DECLARE @vdt_partition_date DATETIME;
        SELECT  @vdt_partition_date = current_partition_date
        FROM    EDW_PREPROD.dbo.partition_manager
        WHERE   table_name = 'ALL';

		DROP TABLE IF EXISTS #missingAudit

		;WITH CTE AS
		(
			SELECT AuditNumber FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RDA
			WHERE accounting_period_date >= @vdt_partition_date AND source_key = 3
		)
		SELECT DISTINCT
			AuditNbr
			INTO #missingAudit
        FROM	EDW_Staging.dbo.TDS_ACCOUNT_DRW t
			INNER JOIN EDW_PREPROD..MAP_TIME mtap ON t.ACCOUNTING_PERIOD_MONTH__ = mtap.BE_ID
		WHERE
			mtap.K1PERIOD_OF_TIME >= @vdt_partition_date
			AND NOT EXISTS
			(
				SELECT TOP 1 * FROM CTE	WHERE CTE.AuditNumber = t.AuditNbr COLLATE DATABASE_DEFAULT
			)
		OPTION (RECOMPILE)

        INSERT  INTO EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
                ( CEDED_MSTR_PLCY_OID ,
                  DIRECT_MSTR_PLCY_OID ,
                  ACCT_MSTR_OID ,
                  ACCOUNTED_FROM_DAY__OID ,
                  ACCOUNTED_TO_DAY__OID ,
                  ACCOUNTING_DAY__OID ,
                  ACCOUNTING_PERIOD_MONTH__ ,
                  ALLOC_STATUS_OID ,
                  ENTRY_DATE_DAY__OID ,
                  GROSS_RI_OID ,
                  JRNL_OID ,
                  ORIG_ORIG_CURR_OID ,
                  PART_OID ,
                  REPORTING_DAY__OID ,
                  TRANSACTION_DATE_DAY__OID ,
                  SETTLEMENT_ORIG_CURR_OID ,
                  PAYEE_OID ,
                  TXN_ORIGIN_OID ,
                  TXN_TYPE_OID ,
                  TRANSACTION_ASSURED_OID ,
                  TXN_BRCH_OID ,
                  TRANSACTION_BROKER_OID ,
                  TRANSACTION_INSURER_OID ,
                  NARRATIVE_OID ,
                  TRANSACTION_LOB_OID ,
                  TRANSACTION_ASLOB_OID ,
                  PREALLOCATION_GROUP_OID ,
                  TRANSACTION_DATE ,
                  TRANSACTION_REFERENCE ,
                  TRANS_REF1 ,
                  TRANS_REF2 ,
                  AuditNumber ,
                  StatsLedgerSeq ,
                  StatsHeaderSeq ,
                  StatsPostingSeq ,
                  SettlementDue_DT ,
                  TransDesc ,
                  WRITE_OFF_AMT_USD ,
                  CLSD_AMT_ORIG ,
                  CLSD_AMT_USD ,
                  SETTLE_EXC_DIFF_USD ,
                  TOT_ALLOC_AMT_ORIG ,
                  TOT_ALLOC_AMT_USD ,
                  TOT_UNALLOCATED_ORIG ,
                  TOT_UNALLOCATED_USD ,
                  WRITE_OFF_AMT_ORIG ,
                  WRITEOFFAMTSETT ,
                  BANK_ACCT_DESC ,
                  CLSD_AMT_SETT ,
                  SETTLE_EXC_DIFF_SETT ,
                  POLICY_SOURCE ,
                  TRANSACTIONICP ,
                  TRANSACTIONICPFLAG ,
                  accounting_period_date ,
                  source_key
		        )
                SELECT  CEDED_MSTR_PLCY_OID ,
                        DIRECT_MSTR_PLCY_OID ,
                        ACCT_MSTR_OID ,
                        ACCOUNTED_FROM_DAY__OID ,
                        ACCOUNTED_TO_DAY__OID ,
                        ACCOUNTING_DAY__OID ,
                        ACCOUNTING_PERIOD_MONTH__ ,
                        ALLOC_STATUS_OID ,
                        ENTRY_DATE_DAY__OID ,
                        GROSS_RI_OID ,
                        JRNL_OID ,
                        ORIG_ORIG_CURR_OID ,
                        PART_OID ,
                        REPORTING_DAY__OID ,
                        TRANSACTION_DATE_DAY__OID ,
                        SETTLEMENT_ORIG_CURR_OID ,
                        PAYEE_OID ,
                        TXN_ORIGIN_OID ,
                        TXN_TYPE_OID ,
                        TRANSACTION_ASSURED_OID ,
                        TXN_BRCH_OID ,
                        TRANSACTION_BROKER_OID ,
                        TRANSACTION_INSURER_OID ,
                        NARRATIVE_OID ,
                        TRANSACTION_LOB_OID ,
                        TRANSACTION_ASLOB_OID ,
                        PREALLOCATION_GROUP_OID ,
                        TRANSACTION_DATE ,
                        TRANSACTION_REFERENCE ,
                        TRANS_REF1 ,
                        TRANS_REF2 ,
                        t.AuditNbr ,
                        StatsLedgerSeq ,
                        StatsHeaderSeq ,
                        StatsPostingSeq ,
                        SettlementDue_DT ,
                        LEFT(TransDesc, 55) AS TransDesc ,
                        WRITE_OFF_AMT_USD ,
                        CLSD_AMT_ORIG ,
                        CLSD_AMT_USD ,
                        SETTLE_EXC_DIFF_USD ,
                        TOT_ALLOC_AMT_ORIG ,
                        TOT_ALLOC_AMT_USD ,
                        TOT_UNALLOCATED_ORIG ,
                        TOT_UNALLOCATED_USD ,
                        WRITE_OFF_AMT_ORIG ,
                        WRITEOFFAMTSETT ,
                        BANK_ACCT_DESC ,
                        CLSD_AMT_SETT ,
                        SETTLE_EXC_DIFF_SETT ,
                        POLICY_SOURCE ,
                        TRANSACTIONICP ,
                        TRANSACTIONICPFLAG ,
                        mtap.K1PERIOD_OF_TIME ,
                        3 -- source key dragon
                FROM    EDW_Staging.dbo.TDS_ACCOUNT_DRW t
						INNER JOIN #missingAudit MI ON MI.AuditNbr = t.AuditNbr
                        INNER JOIN EDW_PREPROD..MAP_TIME mtap ON t.ACCOUNTING_PERIOD_MONTH__ = mtap.BE_ID
                WHERE   mtap.K1PERIOD_OF_TIME >= @vdt_partition_date					
        OPTION  ( MAXDOP 4 );

/*
     -- OPENBOX and GENIUS INSERT
 /*Insert into RSDA_IN, Openbox and Genius data that was already existing in RSDA table*/
         INSERT INTO EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT_IN 
            SELECT * FROM EDW_PREPROD.whsusr.RS_DIRECT_ACCOUNT WHERE source_key IN (1,2) 
            AND accounting_period_date>=(SELECT current_partition_date FROM EDW_PREPROD.dbo.partition_manager);
*/

-- FIX for updates outside of partition date
--BEGIN TRANSACTION
		/*
		-- VlSavchuk - the update is not needed due to update of historical data
        UPDATE  rs
        SET
                ALLOC_STATUS_OID = tds.ALLOCATION_STATUS ,
                TOT_ALLOC_AMT_ORIG = tds.TOTALLOCAMTORIG ,
                TOT_ALLOC_AMT_USD = tds.TOTALLOCAMTUSD ,
                CLSD_AMT_ORIG = tds.CLOSEDAMTORIG ,
                CLSD_AMT_USD = tds.CLOSEDAMTUSD ,
                WRITE_OFF_AMT_ORIG = WRITEOFFAMTORIG ,
                WRITEOFFAMTSETT = tds.WRITEOFFAMTSETT ,
                WRITE_OFF_AMT_USD = tds.WRITEOFFAMTUSD ,
                SETTLE_EXC_DIFF_USD = tds.SETTLEEXCDIFFUSD ,
                TOT_UNALLOCATED_ORIG = tds.TOT_UNALLOCATED_ORIG ,
                TOT_UNALLOCATED_USD = tds.TOT_UNALLOCATED_USD,
                SettlementDue_DT = tds.SettlementDue_DT
		FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rs
                INNER JOIN ( SELECT DISTINCT
                                    tds.AuditNbr AS AuditNumber ,
                                    StatsHeaderSeq ,
                                    StatsPostingSeq ,
                                    StatsLedgerSeq ,
                                    ALLOC_STATUS_OID  AS ALLOCATION_STATUS,
                                    TOT_ALLOC_AMT_ORIG as TOTALLOCAMTORIG ,
                                    TOT_ALLOC_AMT_USD as TOTALLOCAMTUSD ,
                                    CLSD_AMT_ORIG AS  CLOSEDAMTORIG ,
                                    CLSD_AMT_USD as CLOSEDAMTUSD ,
                                    WRITE_OFF_AMT_ORIG AS  WRITEOFFAMTORIG ,
                                    WRITEOFFAMTSETT ,
                                    WRITE_OFF_AMT_USD WRITEOFFAMTUSD ,
                                    SETTLE_EXC_DIFF_USD as SETTLEEXCDIFFUSD ,
                                    ISNULL(CLSD_AMT_ORIG, 0)
                                    - ISNULL(TOT_ALLOC_AMT_ORIG, 0)
                                    - ISNULL(WRITE_OFF_AMT_ORIG, 0) AS TOT_UNALLOCATED_ORIG ,
                                    ISNULL(CLSD_AMT_USD, 0)
                                    - ISNULL(TOT_ALLOC_AMT_USD, 0)
                                    - ISNULL(WRITE_OFF_AMT_USD, 0)
                                    - ISNULL(SETTLE_EXC_DIFF_USD, 0) AS TOT_UNALLOCATED_USD,
                                     TRANSACTION_ASLOB_OID,
									 SettlementDue_DT,
									 TRANSACTION_LOB_OID

                             FROM   EDW_Staging.dbo.TDS_ACCOUNT_DRW tds
								INNER JOIN #missingAudit MA ON MA.AuditNbr = tds.AuditNbr
                           ) tds ON tds.AuditNumber = rs.AuditNumber COLLATE database_default
                                    AND tds.StatsHeaderSeq = rs.StatsHeaderSeq COLLATE database_default
                                    AND tds.StatsPostingSeq = rs.StatsPostingSeq COLLATE database_default
                                    AND tds.StatsLedgerSeq = rs.StatsLedgerSeq COLLATE DATABASE_DEFAULT
                                    AND tds.TRANSACTION_ASLOB_OID = rs.TRANSACTION_ASLOB_OID COLLATE DATABASE_DEFAULT
									AND tds.TRANSACTION_LOB_OID=rs.TRANSACTION_LOB_OID COLLATE database_default
        WHERE    
			rs.accounting_period_date >= @vdt_partition_date					
		AND (
			(rs.ALLOC_STATUS_OID <> tds.ALLOCATION_STATUS COLLATE database_default)
			OR 
			(rs.ALLOC_STATUS_OID = tds.ALLOCATION_STATUS COLLATE database_default AND ABS(ISNULL(rs.TOT_ALLOC_AMT_USD,0)-ISNULL(tds.TOTALLOCAMTUSD,0))>1 )
			OR 
			(CONVERT(VARCHAR(10),rs.SettlementDue_DT,101)<>CONVERT(VARCHAR(10),tds.SettlementDue_DT,101))
			)
			*/
--COMMIT;
-- END FIX for updates outside of partition date



						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	

