-- Database: EDW_Staging
-- Schema: vault
-- Procedure: usp_load_TDS_FINANCIALS




CREATE PROCEDURE [vault].[usp_load_TDS_FINANCIALS] 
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

        BEGIN TRANSACTION 

			-- Set Source key --
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'VAULT'
	
		/*Get the max available currency exchange rate date*/
		--PY: Assuming: Vault will have USD amounts only. Exchange rate not required.
		/*
		DECLARE @max_available_rate_date VARCHAR(10); 
		SELECT  @max_available_rate_date = MAX(JoinMonth)
		FROM    EDW_PREPROD..LOOKUP_GENIUS_CURRENCYRATES;
		*/
		--stage tds data at item-section level--
        

				/*delete table before load*/		        
				TRUNCATE TABLE   EDW_Staging.VAULT.TDS_Financials	
		  
            --------------------------------------------------Premium ---------------------------------------------


 SELECT * INTO #T FROM (
               select  
                      T.GenericTransactionID
                     ,TransactionType
                     ,LK.Rev_Code AS RevenueCode 
                     ,CASE 
                          WHEN Rev_Code='PRM' THEN 'Y'
                            ELSE '-9999'
                            END AS PremiumFlag
                     ,2 AS AccumulationSequence --Premium
                     ,CoverageCurrentTermAmount*LK.Commision_Rate AS TransactionAmount
                     ,CoverageCurrentTermAmount*LK.Commision_Rate AS TransactionAmountUSD
                     ,CoverageCurrentTermAmount*LK.Commision_Rate AS TotAllocAmtOrig
                     ,CoverageCurrentTermAmount*LK.Commision_Rate AS TotAllocAmtUSD
                     ,CT.[Chargetype] AS TransDesc 
                     ,TransactionIssueDate
					 ,T.TransactionEffectiveDate
                     ,PolicyEffectiveDate 
                     ,PolicyExpirationDate
                     ,TransactionProcessedDate
                     ,ProducerId
                     ,InsuredId
                     ,PolicyNumber
                     ,PolicyNumber + '_' + ISNULL(Ct.GenericInstanceNumber,'X')    AS plcy_sect_cd
                     ,PolicyNumber + '_' + ISNULL(Ct.GenericInstanceNumber,'X') + '_' + CAST(CoverageID AS VARCHAR(10)) AS plcy_sect_det_cd
                     ,IssuingCompany
                     ,Insurer_Cd          
                      ,CoverageID
					  --,ct.GenericInstanceNumber    
            FROM AW_SRC.Vault.Transactions T
      INNER JOIN AW_SRC.VAULT.Coveragetrx Ct  
	           ON Ct.TransactionID = T.TransactionId
      INNER JOIN DM_DataStandard.Vault.Commision_Lookup LK
                   ON  LK.[Chargetype]=ct.[Chargetype] and  IssuingCompany=LK.Commision_From 
				   	AND T.TransactionIssueDate BETWEEN lk.start_date AND Lk.end_date --01/28-2019 Added to Shuld not effect the old Data
      WHERE  CAST(ISNULL(CoverageCurrentTermAmount,0.00) AS Decimal(15,8))!='0.00000000'
                       and T.Row_Status='Processed' -- and CoverageID=473424
					   and ct.Row_Status='Processed'
                           )X






                           INSERT  INTO EDW_Staging.VAULT.TDS_Financials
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
								  ,REINSDESIGNATIONCODE1
								  ,GenericTransactionID
								  --,GenericInstanceNumber
                           )
						   

                           
       SELECT                              
                                    lob.EDWSectionCode AS PolicyCoverageCode
                                    ,'-9999' AS RIPolicyCoverageCode
                                    , plcy_sect_det_cd AS PolicySectionDetailCode
                                    ,'-9999' AS RIPolicySectionDetailCode
                                    ,CASE WHEN t.TransactionIssueDate  <= '2019-01-11 12:14:01.033'  THEN  d.new_transaction_date 
									ELSE ND.new_transaction_date END
									 AS Time_TransactionDate 
                                    ,LEFT(trn_d.kalido_join_date, 7) + 'D01' AS Time_AccountingDate -- TransactionProcessedDate,ProducerId
                                    ,LEFT(trn_d.kalido_join_date, 7) + 'D01' AS Time_ReportingDate --TransactionProcessedDate,ProducerId
                                    ,trn_d.kalido_join_date AS Time_EntryDate             -- TransactionIssueDate
                                    ,com_d.kalido_join_date AS Time_AccountedFromDate -- PolicyEffectiveDate 
                                    ,exp_d.kalido_join_date AS Time_AccountedToDate  -- Policy Expiry date
                                    ,LEFT(trn_d.kalido_join_date, 7) AS Time_AccountingPeriod -- TransactionProcessedDate,ProducerId.
                                    ,trn_d.kalido_join_date AS Time_GeniusTransactionDate
                                    ,'-9999' AS Participant_MajorParticipantCode
                                    ,'-9999' AS Participant_MinorParticipantCode
                                    ,'3' AS JournalTypeCode --?
                                    ,ty.EDW_TransactionTypeCode AS TransactionTypeCode
                                    ,t.RevenueCode  AS RevenueCode
                                    ,'USD' AS OrigCurrencyCode --Default for Vault
                                    ,'1' AS GrossRICode
                                    ,t.PremiumFlag AS PremiumFlag -- else '-9999'
                                    /*,(CASE      WHEN t.RevenueCode IN ('PRM','DC') THEN '1'
                                                    WHEN t.RevenueCode IN ('COM','BRK') THEN '2'
                                                    WHEN t.RevenueCode IN ('CH','SP','ST') OR t.IAXCV_CAT = 'TX' THEN '3'
                                                ELSE '-9999' END) AS AccumulationSequence*/
                                    ,1 AS AccumulationSequence --Premium
                                    ,Cast(t.TransactionAmount AS Decimal(20,2)) AS TransactionAmount
                                    ,Cast( t.TransactionAmountUSD AS Decimal(20,2)) AS TransactionAmountUSD
                                    ,1 AS ExchangeRate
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
                                    ,bch.branchcode AS TransactionBranchCode
                                    ,('VAULTB' + t.ProducerId)  AS TransactionBrokerCode --PY: Should we use policy broker code instead?
                                    ,t.Insurer_Cd AS TransactionInsurerCode
                                    ,('VAULTA' + t.InsuredId) AS TransactionAssuredCode --PY: Policy assured?
                                    ,'-9999' AS NarrativeGroupCode
                                    ,t.TransDesc AS TransDesc --r.EDW_RevenueCodeDescription
                                    ,'VAULT'+ t.PolicyNumber AS TransactionRef1
									,CASE WHEN TransactionIssueDate > '2020-03-21 00:00:00.000'
									THEN 
                                    T.GenericTransactionID 
									ELSE 
									'000'  --Endorsement number
									   END AS TransactionRef2
                                    ,0.00 AS ClosedAmtOrig
                                    ,0.00 AS ClosedAmtAcct
                                    ,CAST(t.TotAllocAmtOrig AS Decimal(20,2)) AS TotAllocAmtOrig
                                    ,CAST(t.TotAllocAmtUSD AS Decimal(20,2)) AS TotAllocAmtUSD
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
                                    ,lob.aslob AS TransactionASLOB
                                    ,0.00 AS ICP
                                    ,'Gross' AS ICPFlag
                                    ,LEFT(adjtrn_d.kalido_join_date, 7) AS Time_AdjustedAccountingPeriod
                                    ,policy.PolicyNumber AS policy_code
                                    ,1 AS loaded_by_subquery
                                    ,12 AS source_key
                                    ,ISNULL(lob.productcode,'-9999') AS transaction_product_dept_code                                                     
                                    ,'USD' AS reporting_currency_code_1
                                    ,NULL AS reporting_currency_code_2
                                    ,1
                                    ,NULL AS reporting_currency_rate_2
									,LEFT(ReinsuranceDesignation,5)
									,T.GenericTransactionID
									--,T.GenericInstanceNumber
                                         
            FROM
                                    #T t WITH (NOLOCK)
                                    LEFT OUTER JOIN AW_SRC.VAULT.Submission  AS policy WITH (NOLOCK)
                                                                        ON  t.GenericTransactionID = policy.GenericTransactionID --PY: It Should be Submission ID
                                                                -- AND t.IUWP2_POL_ENDT_NO = policy.IUWP1_POL_ENDT_NO
                                                       
                                    /* PY: Revenue code will be hard coded*/
                                    --LEFT OUTER JOIN DM_DataStandard.VAULT.RevenueCodeMap r ON r.EDW_RevenueCode = t.RevenueCode
                                                       
                                    LEFT OUTER JOIN DM_DataStandard.VAULT.TransactionTypeMap ty ON ty.VAULT_TransactionTypeCode = t.TransactionType
									
								CROSS APPLY AW_STG.dbo.get_transaction_date (CAST((CAST(t.PolicyEffectiveDate AS DATE)) AS DATETIME),CAST((CAST(t.TransactionIssueDate  AS DATE)) AS DATETIME)) d
								
								CROSS APPLY AW_STG.dbo.get_transaction_date (CAST((CAST(t.TransactionIssueDate  AS DATE)) AS DATETIME),CAST((CAST(t.PolicyEffectiveDate AS DATE)) AS DATETIME)) ND --SM 01/92019
								-- date will fix the above Wrong accounting period for those transactions came after 01112019
								/* posting date was originally being used as the date we determined the new transaction date with.
								to avoid a shift in the audit numbers the below pd join has been added to retain consistent audit number generation
								*/	
								CROSS APPLY AW_STG.dbo.get_transaction_date (CAST((CAST(t.TransactionProcessedDate AS DATE)) AS DATETIME),CAST((CAST(t.PolicyEffectiveDate AS DATE)) AS DATETIME)) Ad 	
								 	 				
								CROSS APPLY AW_STG.dbo.get_transaction_date (CAST((CAST(t.TransactionIssueDate AS DATE)) AS DATETIME),CAST((CAST(t.TransactionIssueDate  AS DATE)) AS DATETIME)) pd
                                   ---- LEFT OUTER JOIN ETL.dbo.day ent_d ON CAST(d.new_transaction_date AS DATE) = ent_d.sql_date
                                    LEFT OUTER JOIN ETL.dbo.day com_d ON CAST(t.TransactionEffectiveDate AS DATE) = com_d.sql_date --transaction FROM date
                                    LEFT OUTER JOIN ETL.dbo.day exp_d ON CAST(t.PolicyExpirationDate AS DATE) = exp_d.sql_date
                                  --CROSS APPLY AW_STG.dbo.get_transaction_date (VAULT.convert_to_date(policy.IUWP1_ENT_DT),VAULT.convert_to_date(t.IUWP1_ICP_DT)) d
                                    LEFT OUTER JOIN ETL.dbo.day trn_d ON 
									CASE WHEN t.TransactionIssueDate  <= '2019-04-05 00:00:00.000'  THEN  CAST(d.new_transaction_date  AS Date)
									ELSE CAST(ND.new_transaction_date  AS Date)  END = trn_d.sql_date --This date is coming as numbers
									  LEFT OUTER JOIN ETL.dbo.day adjtrn_d ON 
									 CAST(Ad.new_transaction_date  AS DATE) = adjtrn_d.sql_date
									 
                                 -- LEFT OUTER JOIN DM_DataStandard.VAULT.Map_Vault_LOB lob on lob.ProductName = policy.ProductCode and lob.source_key = 12
								    LEFT OUTER JOIN DM_DataStandard.VAULT.Map_Vault_LOB lob on lob.OneshieldCovID = t.coverageid and lob.source_key = 12
                                    LEFT JOIN    EDW_STAGING.VAULT.Branch Bch
                                        ON 
                                bch.branchname= CASE WHEN policy.Branch='St Petersburg FL' THEN 'AWAC Miami' Else policy.Branch END       
								where  policy.Row_Status='Processed' AND  Inserted_Date > GETDATE() -35	
/*Add revenue code in future if required */
 
                                         
              --Generate Audit numbers--
        UPDATE  EDW_Staging.VAULT.TDS_Financials
        SET     AuditNumber = CAST(HASHBYTES('MD5',CONCAT(
                                                PolicySectionDetailCode ,
                                                GenericTransactionID,
                                                RevenueCode,
                                                TransactionBrokerCode,
												--TransactionAmount,
                                                TransactionInsurerCode,
                                                TransactionAssuredCode,
                                                TransactionTypeCode,
                                                Time_EntryDate)) AS VARCHAR(34)),
                           concatenated_audit_string = CONCAT(PolicySectionDetailCode,'_',
                                                    RIPolicySectionDetailCode,'_',
                                                    Participant_MajorParticipantCode,'_',
                                                    TransactionAmount,'_',
                                                    RevenueCode,'_',
                                                    TransactionRef2,'_',
                                                    Time_EntryDate)
        WHERE   source_key = @source_key;

		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG();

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

        SET @vs_user_message = 'Error: Loading table_name between '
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

 END CATCH;	
















