-- Database: EDW_Staging
-- Schema: FGEN
-- Procedure: usp_load_TDS_FINANCIALS_SG


CREATE PROCEDURE [FGEN].[usp_load_tds_financials_sg]
AS
    SET NOCOUNT ON;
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

		-- Set Source key --
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'FGEN SINGAPORE';
	
		/*Get the max available currency exchange rate date*/
		DECLARE @max_available_rate_date VARCHAR(10); 
		SELECT  @max_available_rate_date = MAX(JoinMonth)
		FROM    EDW_PREPROD..LOOKUP_GENIUS_CURRENCYRATES;

		--stage tds data at item-section level--
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#tds_coverage') )
        DROP TABLE #tds_coverage;

		SELECT	IUWP2_POL_NO,
				IUWP2_POL_ENDT_NO,
				IUWP2_ITEM_NO,
				IUWP2_SECT_NO,
				c.IAXCV_CAT,
				CASE WHEN pm.IUWP1_CAT_CD = 'D' AND rev.EDW_RevenueCode = 'COM' THEN 'BRK'
					 WHEN pm.IUWP1_CAT_CD = 'D' AND rev.EDW_RevenueCode = 'TX' THEN 
														(CASE	WHEN t.IACOD_COVG_CD = 'ZAGST' THEN 'GBD'
																WHEN t.IACOD_COVG_CD = 'ZCGST' THEN 'GSD'
																WHEN t.IACOD_COVG_CD = 'ZORTX' THEN 'OR' END)
					 WHEN pm.IUWP1_CAT_CD != 'D' AND rev.EDW_RevenueCode = 'TX' THEN 
														(CASE	WHEN t.IACOD_COVG_CD = 'ZAGST' THEN 'GSC'
																WHEN t.IACOD_COVG_CD = 'ZCGST' THEN 'GSD'
																WHEN t.IACOD_COVG_CD = 'ZORTX' THEN 'OR' END)
					 ELSE rev.EDW_RevenueCode END AS RevenueCode,
				rev.EDW_RevenueCodeDescription AS RevenueCodeDescription,
				t.IUWP2_PREM_CURR,
				MIN(endt0.IUWP1_ICP_DT) AS IUWP1_ICP_DT,
				SUM(t.ILTOT_COVG_BASE_AMT) AS TransactionAmount,
				SUM(t.ILTOT_COVG_BASE_AMT * x.ExchangeRate) AS TransactionAmountUSD,
				SUM(t.ILTOT_COVG_BASE_AMT * 0) AS DiscountOrig,
				SUM(t.ILTOT_COVG_BASE_AMT * 0 ) AS DiscountUSD,
				SUM(CASE WHEN c.IAXCV_CAT = 'DC' AND c.IAXCV_LEVEL = 'P' THEN t.ILTOT_COVG_BASE_AMT ELSE 0 END) AS PolicyDiscount,
				SUM(CASE WHEN c.IAXCV_CAT = 'DC' AND c.IAXCV_LEVEL = 'P' THEN t.ILTOT_COVG_BASE_AMT * x.ExchangeRate ELSE 0 END	) AS PolicyDiscountUSD
		INTO	#tds_coverage
		FROM	
				AW_SRC.FGEN_SG.IUMPLIC t 
				LEFT JOIN AW_SRC.FGEN_SG.IAXMCVCD c ON c.IAXCV_CD = t.IACOD_COVG_CD
				LEFT JOIN DM_DataStandard.fgen.RevenueCodeMap rev ON rev.FGEN_RevenueCode = c.IAXCV_CAT
				LEFT OUTER JOIN AW_SRC.FGEN_SG.IUMPL1A AS pm WITH (NOLOCK)	ON t.IUWP2_POL_NO = pm.IUWP1_POL_NO
																			AND t.IUWP2_POL_ENDT_NO = pm.IUWP1_POL_ENDT_NO
				LEFT OUTER JOIN AW_SRC.FGEN_SG.IUMPL1A endt0	ON t.IUWP2_POL_NO = endt0.IUWP1_POL_NO 
																AND endt0.IUWP1_POL_ENDT_NO = '000'
				CROSS APPLY AW_STG.dbo.get_transaction_date (FGEN.convert_to_date(pm.IUWP1_ENT_DT),FGEN.convert_to_date(endt0.IUWP1_ICP_DT)) apd												  
				LEFT OUTER JOIN ETL.dbo.day trn_d ON apd.new_transaction_date = trn_d.sql_date
				LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS x 
															ON t.IUWP2_PREM_CURR = x.CurrencyCode COLLATE DATABASE_DEFAULT
															AND x.JoinMonth = (CASE WHEN trn_d.accounting_period_code > @max_available_rate_date THEN @max_available_rate_date ELSE trn_d.accounting_period_code END)
		WHERE	
				ILTOT_COVG_BASE_AMT != 0
				AND ISNULL(c.IAXCV_SUBCAT,'Non Override') != 'OR'
		GROUP BY
				IUWP2_POL_NO,
				IUWP2_POL_ENDT_NO,
				IUWP2_ITEM_NO,
				IUWP2_SECT_NO,
				c.IAXCV_CAT,
				(CASE WHEN pm.IUWP1_CAT_CD = 'D' AND rev.EDW_RevenueCode = 'COM' THEN 'BRK'
					 WHEN pm.IUWP1_CAT_CD = 'D' AND rev.EDW_RevenueCode = 'TX' THEN 
														(CASE	WHEN t.IACOD_COVG_CD = 'ZAGST' THEN 'GBD'
																WHEN t.IACOD_COVG_CD = 'ZCGST' THEN 'GSD'
																WHEN t.IACOD_COVG_CD = 'ZORTX' THEN 'OR' END)
					 WHEN pm.IUWP1_CAT_CD != 'D' AND rev.EDW_RevenueCode = 'TX' THEN 
														(CASE	WHEN t.IACOD_COVG_CD = 'ZAGST' THEN 'GSC'
																WHEN t.IACOD_COVG_CD = 'ZCGST' THEN 'GSD'
																WHEN t.IACOD_COVG_CD = 'ZORTX' THEN 'OR' END)
					 ELSE rev.EDW_RevenueCode END),
				EDW_RevenueCodeDescription,
				t.IUWP2_PREM_CURR;
			
			--Insert PRM rows for endorsements where there is no Premium but only Discount--
			INSERT  INTO #tds_coverage
                                ( IUWP2_POL_NO ,
                                  IUWP2_POL_ENDT_NO ,
                                  IUWP2_ITEM_NO ,
                                  IUWP2_SECT_NO ,
								  IAXCV_CAT ,
                                  RevenueCode ,
                                  RevenueCodeDescription ,
                                  IUWP2_PREM_CURR ,
                                  IUWP1_ICP_DT ,
                                  TransactionAmount ,
                                  TransactionAmountUSD ,
                                  DiscountOrig ,
                                  DiscountUSD ,
                                  PolicyDiscount ,
                                  PolicyDiscountUSD
                                )
                                SELECT  a.IUWP2_POL_NO ,
                                        a.IUWP2_POL_ENDT_NO ,
                                        a.IUWP2_ITEM_NO ,
                                        a.IUWP2_SECT_NO ,
										'PR' AS IAXCV_CAT ,
                                        'PRM' AS RevenueCode ,
                                        'Premium' AS RevenueCodeDescription ,
                                        a.IUWP2_PREM_CURR ,
                                        a.IUWP1_ICP_DT ,
                                        0 AS TransactionAmount ,
                                        0 AS TransactionAmountUSD ,
                                        0 AS DiscountOrig ,
                                        0 AS DiscountUSD ,
                                        0 AS PolicyDiscount ,
                                        0 AS PolicyDiscountUSD
                                FROM    #tds_coverage a
                                        LEFT JOIN #tds_coverage noprm ON a.IUWP2_POL_NO = noprm.IUWP2_POL_NO
                                                              AND a.IUWP2_POL_ENDT_NO = noprm.IUWP2_POL_ENDT_NO
															  AND a.IUWP2_ITEM_NO = noprm.IUWP2_ITEM_NO
															  AND a.IUWP2_SECT_NO = noprm.IUWP2_SECT_NO
                                                              AND noprm.RevenueCode = 'PRM'
                                WHERE   a.RevenueCode = 'DC'
                                        AND noprm.IUWP2_POL_NO IS NULL;
										
			--Update the discount amounts to the premium rows, so the Premium row has the discount factored--
			UPDATE	p
			SET		p.DiscountOrig = ISNULL(d.TransactionAmount,0),
					p.DiscountUSD = ISNULL(d.TransactionAmountUSD,0)
			FROM 
					#tds_coverage p
					LEFT JOIN #tds_coverage d ON d.IUWP2_POL_NO = p.IUWP2_POL_NO
												 AND d.IUWP2_POL_ENDT_NO = p.IUWP2_POL_ENDT_NO
												 AND d.IUWP2_ITEM_NO = p.IUWP2_ITEM_NO
												 AND d.IUWP2_SECT_NO = p.IUWP2_SECT_NO
												 AND d.IAXCV_CAT = 'DC'
			WHERE	
					p.IAXCV_CAT = 'PR';

				/*delete table before load*/		        
				DELETE  EDW_Staging.FGEN.TDS_Financials		
				WHERE   source_key = @source_key; 

		
				INSERT  INTO EDW_Staging.FGEN.TDS_Financials
                ( 
					 PolicyCoverageCode
					,RIPolicyCoverageCode
					,PolicySectionDetailCode
					,RIPolicySectionDetailCode
					,Time_TransactionDate
					,Time_AccountingDate
					,Time_ReportingDate
					,Time_EntryDate
					,Time_AccountedFromDate
					,Time_AccountedToDate
					,Time_AccountingPeriod
					,Time_GeniusTransactionDate
					,Participant_MajorParticipantCode
					,Participant_MinorParticipantCode
					,JournalTypeCode
					,TransactionTypeCode
					,RevenueCode
					,OrigCurrencyCode
					,GrossRICode
					,PremiumFlag
					,AccumulationSequence
					,TransactionAmount
					,TransactionAmountUSD
					,ExchangeRate
					,AuditNumber
					,CededPremiumPercentage
					,StatsLedgerSeq
					,EarningsStart
					,EarningsEnd
					,TotalEarningDays
					,Participant_ShareOfWhole
					,StatsHeaderSeq
					,PayeeCode
					,ClaimsSectionCode
					,StatsSecSeq
					,StatsAmtSeq
					,StatsPostingSeq
					,OrigBrkrCode
					,TransactionBranchCode
					,TransactionBrokerCode
					,TransactionInsurerCode
					,TransactionAssuredCode
					,NarrativeGroupCode
					,TransDesc
					,TransactionRef1
					,TransactionRef2
					,ClosedAmtOrig
					,ClosedAmtAcct
					,TotAllocAmtOrig
					,TotAllocAmtUSD
					,SettXDiffUSD
					,WriteOffOrig
					,WriteOffUSD
					,WriteOffSett
					,WriteOffSettCurr
					,SettlementDueDate
					,AllocationStatus
					,TotUnallocAmtOrig
					,TotUnallocAmtUSD
					,PreAllocationGroup
					,LineOfBusinessCode
					,LineOfBusiness
					,TransactionASLOB
					,ICP
					,ICPFlag
					,Time_AdjustedAccountingPeriod
					,policy_code
					,loaded_by_subquery
					,source_key
					,transaction_product_dept_code
					,reporting_currency_code_1
					,reporting_currency_code_2
					,reporting_currency_rate_1
					,reporting_currency_rate_2
				)

						SELECT  				 
								 '-9999' AS PolicyCoverageCode
								,'-9999' AS RIPolicyCoverageCode
								,t.IUWP2_POL_NO  + '_' + t.IUWP2_ITEM_NO  + '_' + t.IUWP2_SECT_NO AS PolicySectionDetailCode
								,'-9999' AS RIPolicySectionDetailCode
								,d.new_transaction_date AS Time_TransactionDate --revised
								,LEFT(trn_d.kalido_join_date, 7) + 'D01' AS Time_AccountingDate
								,LEFT(trn_d.kalido_join_date, 7) + 'D01' AS Time_ReportingDate
								,ent_d.kalido_join_date AS Time_EntryDate 		--revised
								,com_d.kalido_join_date AS Time_AccountedFromDate
								,exp_d.kalido_join_date AS Time_AccountedToDate
								,LEFT(trn_d.kalido_join_date, 7) AS Time_AccountingPeriod
								,trn_d.kalido_join_date AS Time_GeniusTransactionDate
								,'-9999' AS Participant_MajorParticipantCode
								,'-9999' AS Participant_MinorParticipantCode
								,'3' AS JournalTypeCode
								,ty.EDW_TransactionTypeCode AS TransactionTypeCode
								,t.RevenueCode AS RevenueCode
								,t.IUWP2_PREM_CURR AS OrigCurrencyCode
								,'1' AS GrossRICode
								,(CASE 	WHEN t.RevenueCode = 'PRM' THEN 'Y' ELSE '-9999' END) AS PremiumFlag
								,(CASE 	WHEN t.RevenueCode IN ('PRM','DC') THEN '1'
										WHEN t.RevenueCode IN ('COM','BRK') THEN '2'
										WHEN t.RevenueCode IN ('CH','SP','ST') OR t.IAXCV_CAT = 'TX' THEN '3'
										ELSE '-9999' END) AS AccumulationSequence
								,CASE WHEN t.IAXCV_CAT = 'DC' THEN t.policyDiscount ELSE (TransactionAmount + DiscountOrig) END AS TransactionAmount
								,CASE WHEN t.IAXCV_CAT = 'DC' THEN t.PolicyDiscountUSD ELSE (TransactionAmountUSD + DiscountUSD) END AS TransactionAmountUSD
								,x.ExchangeRate AS ExchangeRate
								,NULL AS AuditNumber
								,0.00 AS CededPremiumPercentage
								,NULL AS StatsLedgerSeq
								,com_d.sql_date AS EarningsStart
								,exp_d.sql_date AS EarningsEnd
								,DATEDIFF(DAY, com_d.sql_date, exp_d.sql_date) AS TotalEarningDays
								,0.00 AS Participant_ShareOfWhole
								,0 AS StatsHeaderSeq
								,'-9999' AS PayeeCode
								,'-9999' AS ClaimsSectionCode
								,0 AS StatsSecSeq
								,0 AS StatsAmtSeq
								,0 AS StatsPostingSeq
								,'-9999' AS OrigBrkrCode
								,'SINGPO' AS TransactionBranchCode
								,('FSG' + policy.IUWP1_ACC_CD)  AS TransactionBrokerCode
								,'AWSP' AS TransactionInsurerCode
								,('FSG' + policy.IUWP1_CLI_CD) AS TransactionAssuredCode
								,'-9999' AS NarrativeGroupCode
								,r.EDW_RevenueCodeDescription AS TransDesc
								,t.IUWP2_POL_NO AS TransactionRef1
								,t.IUWP2_POL_ENDT_NO AS TransactionRef2
								,0.00 AS ClosedAmtOrig
								,0.00 AS ClosedAmtAcct
								,(CASE WHEN t.IAXCV_CAT = 'DC' THEN 0 ELSE (TransactionAmount + DiscountOrig) END) AS TotAllocAmtOrig
								,(CASE WHEN t.IAXCV_CAT = 'DC' THEN 0 ELSE (TransactionAmountUSD + DiscountUSD) END) AS TotAllocAmtUSD
								,0.00 AS SettXDiffUSD
								,0.00 AS WriteOffOrig
								,0.00 AS WriteOffUSD
								,0.00 AS WriteOffSett
								,0.00 AS WriteOffSettCurr
								,NULL AS SettlementDueDate
								,1 AS AllocationStatus
								,0.00 AS TotUnallocAmtOrig
								,0.00 AS TotUnallocAmtUSD
								,NULL AS PreAllocationGroup
								,lob.EDWSectionCode AS LineOfBusinessCode
								,lob.SectionName AS LineOfBusiness
								,'-9999' AS TransactionASLOB
								,0.85 AS ICP
								,'Gross' AS ICPFlag
								,LEFT(trn_d.kalido_join_date, 7) AS Time_AdjustedAccountingPeriod
								,t.IUWP2_POL_NO AS policy_code
								,1 AS loaded_by_subquery
								,@source_key AS source_key
								,ISNULL(lob.productdepartmentcode,'-9999') AS transaction_product_dept_code								
								,'SGD' AS reporting_currency_code_1
								,NULL AS reporting_currency_code_2
								,CASE WHEN t.IUWP2_PREM_CURR = 'SGD' THEN 1 ELSE item.IUWP2_PREM_CURR_RATE END AS reporting_currency_rate_1
								,NULL AS reporting_currency_rate_2
						FROM
								#tds_coverage t
								LEFT OUTER JOIN AW_SRC.FGEN_SG.IUMPL2I AS item WITH (NOLOCK) 
													ON t.IUWP2_POL_NO = item.IUWP2_POL_NO
												   AND t.IUWP2_POL_ENDT_NO = item.IUWP2_POL_ENDT_NO
												   AND t.IUWP2_ITEM_NO = item.IUWP2_ITEM_NO
												   AND t.IUWP2_SECT_NO = item.IUWP2_SECT_NO
								LEFT OUTER JOIN AW_SRC.FGEN_SG.IUMPL1A AS policy WITH (NOLOCK)
													ON t.IUWP2_POL_NO = policy.IUWP1_POL_NO
												   AND t.IUWP2_POL_ENDT_NO = policy.IUWP1_POL_ENDT_NO
								LEFT OUTER JOIN DM_DataStandard.FGEN.RevenueCodeMap r ON r.EDW_RevenueCode = t.RevenueCode
								LEFT OUTER JOIN DM_DataStandard.FGEN.TransactionTypeMap ty ON ty.FGEN_TransactionTypeCode = policy.IUWP1_ENDT_CD

								LEFT OUTER JOIN ETL.dbo.day ent_d ON FGEN.convert_to_date(policy.IUWP1_ENT_DT) = ent_d.sql_date
								LEFT OUTER JOIN ETL.dbo.day com_d ON FGEN.convert_to_date(t.IUWP1_ICP_DT) = com_d.sql_date
								LEFT OUTER JOIN ETL.dbo.day exp_d ON FGEN.convert_to_date(policy.IUWP1_EXP_DT) = exp_d.sql_date
								CROSS APPLY AW_STG.dbo.get_transaction_date (FGEN.convert_to_date(policy.IUWP1_ENT_DT),FGEN.convert_to_date(t.IUWP1_ICP_DT)) d
								LEFT OUTER JOIN ETL.dbo.day trn_d ON d.new_transaction_date = trn_d.sql_date
								LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS x 
													ON t.IUWP2_PREM_CURR = x.CurrencyCode COLLATE DATABASE_DEFAULT
													AND x.JoinMonth = (CASE WHEN trn_d.accounting_period_code > @max_available_rate_date THEN @max_available_rate_date ELSE trn_d.accounting_period_code END) 
								LEFT OUTER JOIN DM_DataStandard.fgen.map_fgen_lob lob on lob.ClassCode = item.CLASS_CODE and lob.source_key = @source_key
								--LEFT OUTER JOIN AW_SRC.FGEN_SG.PARTY p ON p.PARTYID = policy.IUWP1_ACC_CD;

						
		--Generate Audit numbers--
        UPDATE  EDW_Staging.FGEN.TDS_Financials
        SET     AuditNumber = CAST(HASHBYTES('MD5',
                                             CONCAT(PolicySectionDetailCode,
                                                    RIPolicySectionDetailCode,
                                                    Participant_MajorParticipantCode,
                                                    TransactionAmount,
                                                    RevenueCode,
                                                    TransactionRef2,
                                                    Time_EntryDate)) AS VARCHAR(32)),
				concatenated_audit_string = CONCAT(PolicySectionDetailCode,'_',
                                                    RIPolicySectionDetailCode,'_',
                                                    Participant_MajorParticipantCode,'_',
                                                    TransactionAmount,'_',
                                                    RevenueCode,'_',
                                                    TransactionRef2,'_',
                                                    Time_EntryDate)
        WHERE   source_key = @source_key;
		
SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();

--End of Code--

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

        SET @vs_user_message = 'Error: Loading table_name between '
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
