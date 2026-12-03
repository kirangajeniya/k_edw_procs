-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_allocate_subject_premium_binder1


CREATE PROCEDURE dbo.usp_allocate_subject_premium_binder1
AS 

    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_checkpoint BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) ,
        @v_layer1_ceiling AS NUMERIC(18,0) ,
        @v_layer2_ceiling AS NUMERIC(18,0) ,
        @v_layer3_ceiling AS NUMERIC(18,0) ,
        @v_layer4_ceiling AS NUMERIC(18,0) ,
        @v_PLCY_NBR AS VARCHAR(75) ,
        @v_prod_dept_code AS varchar(30) ,
        @v_lob_code AS varchar(255) ,
		@v_aorta_premium money ,
		@v_aorta_source smallint ,
		@v_aorta_reporting_period datetime
 
    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        --BEGIN TRANSACTION 
				
		truncate table EDW_PREPROD.dbo.LOOKUP_TREATY_BINDER_TRANSACTIONS

		DECLARE @TREATY_ID AS INT ,
		    @TREATY_NAME AS VARCHAR(50) ,
		    @TREATY_TYPE AS VARCHAR(30) ,
		    @POLICY_SOURCE AS VARCHAR(255) ,
		    @TRANSACTION_INSURER_CODE AS VARCHAR(255) ,
		    @TransactionBranchGroup AS VARCHAR(255) ,
		    @TXN_BRCH_CD AS VARCHAR(255) ,
		    @TXN_PROD_DEPT_CD AS VARCHAR(10) ,
		    @TRANSACTION_LINE_OF_BUSIN AS VARCHAR(255) ,
		    @TRANSACTION_ASSURED_CODE AS VARCHAR(255) ,
		    @solvency_II_regulatory_key AS INT ,
		    @PLCY_NBR AS VARCHAR(75) ,
		    @PolicySectionDetailCode AS VARCHAR(30) ,
		    @policyeffdate as datetime ,
		    @policyexpdate as datetime ,
		    @AUDIT_NBR AS VARCHAR(255) ,
		    @STATSHEADERSEQ AS VARCHAR(255) ,
		    @StatsSecSeq AS VARCHAR(255) ,
		    @StatsAmtSeq AS VARCHAR(255) ,
		    @StatsPostingSeq AS VARCHAR(255) ,
		    @StatsLedgerSeq AS VARCHAR(255) ,
		    @EntryDate as datetime ,
		    @AccountingDate as datetime ,
		    @AccountingPeriod AS VARCHAR(8) ,
		    @OriginalCurrencyCode AS VARCHAR(255) ,
		    @ExchangeRate decimal(38,15) ,
		    @AcctPremUSD as money ,
		    @AcctPremOrig as money ,
		    @Occurrence_Limit_USD decimal(20,2) ,
		    @Occurrence_Part_Of_USD decimal(20,2) ,
		    @Occurrence_Attachment_USD decimal(20,2) ,
		    @SIR_USD decimal(20,2) ,
		    @Occurrence_Limit_Orig decimal(20,2) ,
		    @Occurrence_Part_Of_Orig decimal(20,2) ,
		    @Occurrence_Attachment_Orig decimal(20,2) ,
		    @SIR_Orig decimal(20,2) ,
		    @Agg_Limit_USD decimal(20,2) ,
		    @Agg_Part_Of_USD decimal(20,2) ,
		    @Agg_Attachment_USD decimal(20,2) ,
		    @Agg_Limit_Orig decimal(20,2) ,
		    @Agg_Part_Of_Orig decimal(20,2) ,
		    @Agg_Attachment_Orig decimal(20,2) ,
		    @AGG_RETENTION decimal(20,2) ,
		    @PLCY_EXPOSURE_USD decimal(20,2) ,
		    @PLCY_LIMIT_USD decimal(20,2) ,
		    @PLCY_EXCESS_USD decimal(20,2) ,
		    @PLCY_DEDUCTIBLE_USD decimal(20,2) ,
		    @PLCY_EXPOSURE decimal(20,2) ,
		    @PLCY_LIMIT decimal(20,2) ,
		    @PLCY_EXCESS decimal(20,2) ,
		    @PLCY_DEDUCTIBLE decimal(20,2) ,
		    @REINSDESIGNATIONCODE1 AS VARCHAR(10) ,
		    @REINSDESIGNATIONCODE2 AS VARCHAR(10) ,
		    @LAYER1_CEILING AS NUMERIC(18,0) ,
		    @LAYER2_CEILING AS NUMERIC(18,0) ,
		    @LAYER3_CEILING AS NUMERIC(18,0) ,
		    @LAYER4_CEILING AS NUMERIC(18,0) ,
		    @AwwFlag AS VARCHAR(10) ,
		    @MasterAffiliateFlag AS VARCHAR(5) ,
		    @MasterPolicyNumber AS VARCHAR(50) ,
		    @Affiliate_Branch_Group_CD AS VARCHAR(30) ,
		    @AFFILIATE_BRANCH_CD AS VARCHAR(30) ,
		    @AFFILIATE_DEPT_CD AS VARCHAR(30) ,
		    @AFFILIATE_PLCY_LOB_CD AS VARCHAR(30) ,
		    @DARWIN_TRX_ID as int ,
		    @COVERAGE as varchar(10) ,
		    @AGG_LIAB_RETENTION AS VARCHAR(255) ,
		    @AGG_LIAB_EXCH_RT decimal(38,15),
		    @STACKED as varchar(3),
            @STACKED_OVER_SUBID as int,
            @STACKED_OVER_PLCY_NBR as varchar(250),
		    @BINDER_MSTR_PLCY_NBR as varchar(75),
            @BINDER_MSTR_policyeffdate as datetime,
            @BINDER_MSTR_policyexpdate as datetime


		DECLARE reins_trx_cursor CURSOR
		FOR
			SELECT TREATY_ID
			      ,TREATY_NAME
			      ,TREATY_TYPE
			      ,POLICY_SOURCE
			      ,TRANSACTION_INSURER_CODE
			      ,TransactionBranchGroup
			      ,TXN_BRCH_CD
			      ,TXN_PROD_DEPT_CD
			      ,TRANSACTION_LINE_OF_BUSIN
			      ,TRANSACTION_ASSURED_CODE
			      ,solvency_II_regulatory_key
			      ,PLCY_NBR
			      ,PolicySectionDetailCode
			      ,policyeffdate
			      ,policyexpdate
			      ,AUDIT_NBR
			      ,STATSHEADERSEQ
			      ,StatsSecSeq
			      ,StatsAmtSeq
			      ,StatsPostingSeq
			      ,StatsLedgerSeq
			      ,EntryDate
			      ,AccountingDate
			      ,AccountingPeriod
			      ,OriginalCurrencyCode
			      ,ExchangeRate
			      ,AcctPremUSD
			      ,AcctPremOrig
			      ,[Occurrence Limit (USD)]
			      ,[Occurrence Part Of (USD)]
			      ,[Occurrence Attachment (USD)]
			      ,[SIR (USD)]
			      ,[Occurrence Limit (Orig)]
			      ,[Occurrence Part Of (Orig)]
			      ,[Occurrence Attachment (Orig)]
			      ,[SIR (Orig)]
			      ,[Agg Limit (USD)]
			      ,[Agg Part Of (USD)]
			      ,[Agg Attachment (USD)]
			      ,[Agg Limit (Orig)]
			      ,[Agg Part Of (Orig)]
			      ,[Agg Attachment (Orig)]
			      ,AGG_RETENTION
			      ,PLCY_EXPOSURE_USD
			      ,PLCY_LIMIT_USD
			      ,PLCY_EXCESS_USD
			      ,PLCY_DEDUCTIBLE_USD
			      ,PLCY_EXPOSURE
			      ,PLCY_LIMIT
			      ,PLCY_EXCESS
			      ,PLCY_DEDUCTIBLE
			      ,REINSDESIGNATIONCODE1
			      ,REINSDESIGNATIONCODE2
			      ,LAYER1_CEILING
			      ,LAYER2_CEILING
			      ,LAYER3_CEILING
			      ,LAYER4_CEILING
			      ,AwwFlag
			      ,MasterAffiliateFlag
			      ,MasterPolicyNumber
			      ,Affiliate_Branch_Group_CD
			      ,AFFILIATE_BRANCH_CD
			      ,AFFILIATE_DEPT_CD
			      ,AFFILIATE_PLCY_LOB_CD
			      ,DARWIN_TRX_ID
			      ,COVERAGE
			      ,AGG_LIAB_RETENTION
			      ,AGG_LIAB_EXCH_RT
		          ,stacked
				  ,stacked_over_subid
                  ,stacked_over_plcy_nbr
		          ,BINDER_MSTR_PLCY_NBR
				  ,BINDER_MSTR_policyeffdate
                  ,BINDER_MSTR_policyexpdate
			FROM EDW_PREPROD.dbo.v_treaty_allocated_trxs_binder
			where TREATY_TYPE = 'GBLCS' and BINDER_MSTR_PLCY_NBR in ('P09720L16B','P09720L17B','P09720L18B')
			union all
			SELECT TREATY_ID
			      ,TREATY_NAME
			      ,TREATY_TYPE
			      ,POLICY_SOURCE
			      ,TRANSACTION_INSURER_CODE
			      ,TransactionBranchGroup
			      ,TXN_BRCH_CD
			      ,TXN_PROD_DEPT_CD
			      ,TRANSACTION_LINE_OF_BUSIN
			      ,TRANSACTION_ASSURED_CODE
			      ,solvency_II_regulatory_key
			      ,PLCY_NBR
			      ,PolicySectionDetailCode
			      ,policyeffdate
			      ,policyexpdate
			      ,AUDIT_NBR
			      ,STATSHEADERSEQ
			      ,StatsSecSeq
			      ,StatsAmtSeq
			      ,StatsPostingSeq
			      ,StatsLedgerSeq
			      ,EntryDate
			      ,AccountingDate
			      ,AccountingPeriod
			      ,OriginalCurrencyCode
			      ,ExchangeRate
			      ,AcctPremUSD
			      ,AcctPremOrig
			      ,[Occurrence Limit (USD)]
			      ,[Occurrence Part Of (USD)]
			      ,[Occurrence Attachment (USD)]
			      ,[SIR (USD)]
			      ,[Occurrence Limit (Orig)]
			      ,[Occurrence Part Of (Orig)]
			      ,[Occurrence Attachment (Orig)]
			      ,[SIR (Orig)]
			      ,[Agg Limit (USD)]
			      ,[Agg Part Of (USD)]
			      ,[Agg Attachment (USD)]
			      ,[Agg Limit (Orig)]
			      ,[Agg Part Of (Orig)]
			      ,[Agg Attachment (Orig)]
			      ,AGG_RETENTION
			      ,PLCY_EXPOSURE_USD
			      ,PLCY_LIMIT_USD
			      ,PLCY_EXCESS_USD
			      ,PLCY_DEDUCTIBLE_USD
			      ,PLCY_EXPOSURE
			      ,PLCY_LIMIT
			      ,PLCY_EXCESS
			      ,PLCY_DEDUCTIBLE
			      ,REINSDESIGNATIONCODE1
			      ,REINSDESIGNATIONCODE2
			      ,LAYER1_CEILING
			      ,LAYER2_CEILING
			      ,LAYER3_CEILING
			      ,LAYER4_CEILING
			      ,AwwFlag
			      ,MasterAffiliateFlag
			      ,MasterPolicyNumber
			      ,Affiliate_Branch_Group_CD
			      ,AFFILIATE_BRANCH_CD
			      ,AFFILIATE_DEPT_CD
			      ,AFFILIATE_PLCY_LOB_CD
			      ,DARWIN_TRX_ID
			      ,COVERAGE
			      ,AGG_LIAB_RETENTION
			      ,AGG_LIAB_EXCH_RT
		          ,stacked
				  ,stacked_over_subid
                  ,stacked_over_plcy_nbr
		          ,BINDER_MSTR_PLCY_NBR
				  ,BINDER_MSTR_policyeffdate
                  ,BINDER_MSTR_policyexpdate
			  FROM EDW_PREPROD.dbo.v_treaty_unallocated_trxs_binder
			  where TREATY_TYPE = 'GBLCS' and BINDER_MSTR_PLCY_NBR in ('P09720L16B','P09720L17B','P09720L18B')
			  order by TREATY_ID,BINDER_MSTR_PLCY_NBR,policyeffdate,PLCY_NBR,EntryDate
			  
		OPEN reins_trx_cursor

    ALLOCATELOOP:

		FETCH NEXT FROM reins_trx_cursor INTO @TREATY_ID, @TREATY_NAME, @TREATY_TYPE, @POLICY_SOURCE, @TRANSACTION_INSURER_CODE,
                                              @TransactionBranchGroup, @TXN_BRCH_CD, @TXN_PROD_DEPT_CD, @TRANSACTION_LINE_OF_BUSIN,
                                              @TRANSACTION_ASSURED_CODE, @solvency_II_regulatory_key, @PLCY_NBR, @PolicySectionDetailCode,
                                              @policyeffdate, @policyexpdate, @AUDIT_NBR, @STATSHEADERSEQ, @StatsSecSeq, @StatsAmtSeq,
                                              @StatsPostingSeq, @StatsLedgerSeq, @EntryDate, @AccountingDate, @AccountingPeriod, @OriginalCurrencyCode,
                                              @ExchangeRate, @AcctPremUSD, @AcctPremOrig, @Occurrence_Limit_USD, @Occurrence_Part_Of_USD,
                                              @Occurrence_Attachment_USD, @SIR_USD, @Occurrence_Limit_Orig, @Occurrence_Part_Of_Orig,
                                              @Occurrence_Attachment_Orig, @SIR_Orig, @Agg_Limit_USD, @Agg_Part_Of_USD, @Agg_Attachment_USD,
                                              @Agg_Limit_Orig, @Agg_Part_Of_Orig, @Agg_Attachment_Orig, @AGG_RETENTION, @PLCY_EXPOSURE_USD, @PLCY_LIMIT_USD,
                                              @PLCY_EXCESS_USD, @PLCY_DEDUCTIBLE_USD, @PLCY_EXPOSURE, @PLCY_LIMIT, @PLCY_EXCESS, @PLCY_DEDUCTIBLE,
                                              @REINSDESIGNATIONCODE1, @REINSDESIGNATIONCODE2,
                                              @LAYER1_CEILING, @LAYER2_CEILING, @LAYER3_CEILING, @LAYER4_CEILING, @AwwFlag, @MasterAffiliateFlag,
                                              @MasterPolicyNumber, @Affiliate_Branch_Group_CD, @AFFILIATE_BRANCH_CD, @AFFILIATE_DEPT_CD,
                                              @AFFILIATE_PLCY_LOB_CD, @DARWIN_TRX_ID, @COVERAGE, @AGG_LIAB_RETENTION, @AGG_LIAB_EXCH_RT,
		                                      @STACKED, @STACKED_OVER_SUBID, @STACKED_OVER_PLCY_NBR, @BINDER_MSTR_PLCY_NBR, @BINDER_MSTR_policyeffdate,
											  @BINDER_MSTR_policyexpdate
                                         
		IF @@FETCH_STATUS <> 0 
			BEGIN
				GOTO ALLOCATEFINISH
			END
        
		-- Ignore these transactions as they sum to $0 and the polcies don't have a limit and would fail allocation
		if @AUDIT_NBR in ('3608647','3608631','3608645','3608629','LL1356008','LL1469885','LL1355588','LL1469884')
			BEGIN
				GOTO ALLOCATELOOP
			END

		SET @v_layer1_ceiling = @LAYER1_CEILING
		SET @v_layer2_ceiling = @LAYER2_CEILING
		SET @v_layer3_ceiling = @LAYER3_CEILING
		SET @v_layer4_ceiling = @LAYER4_CEILING
        
		IF ISNULL(@AwwFlag,'*') = 'Y' and ISNULL(@MasterAffiliateFlag,'*') in ('A','S')
			BEGIN
				SET @v_PLCY_NBR = @MasterPolicyNumber
				SET @v_prod_dept_code = @AFFILIATE_DEPT_CD
				SET @v_lob_code = @AFFILIATE_PLCY_LOB_CD
			END
		ELSE
			BEGIN
				SET @v_PLCY_NBR = @PLCY_NBR
				SET @v_prod_dept_code = @TXN_PROD_DEPT_CD
				SET @v_lob_code = @TRANSACTION_LINE_OF_BUSIN
			END

		-- For Environmental policies, 2014 gbl cas treaty - coverage is only thru 6/30/2014 - moved to US environmental QS treaty starting 7/1/2014
		if @TREATY_ID = 139 and @v_prod_dept_code = 'C1' and @v_lob_code not like 'C1%' and @policyeffdate >= '7/1/2014'
		BEGIN
			GOTO ALLOCATELOOP
		END

		-- For Environmental policies, 2015 gbl cas treaty - coverage starts 7/1/2015 - US environmental QS treaty covers thru 6/30/2015
		if @TREATY_ID = 150 and @v_prod_dept_code = 'C1' and @v_lob_code not like 'C1%' and @policyeffdate < '7/1/2015'
		BEGIN
			GOTO ALLOCATELOOP
		END

		if @POLICY_SOURCE = 'OPENBOX'
		BEGIN
			SET @REINSDESIGNATIONCODE1 = 'RD107'
			SET @SIR_USD = ISNULL(@PLCY_DEDUCTIBLE_USD,0)
			SET @SIR_Orig = ISNULL(@PLCY_DEDUCTIBLE,0)
		END

		if @v_prod_dept_code = 'C3' and @TransactionBranchGroup = 'Europe' and @REINSDESIGNATIONCODE1 in ('RD101','RD102','RD109','RD110') and @REINSDESIGNATIONCODE2 = ''
		BEGIN
			set @REINSDESIGNATIONCODE2 = 'HUKPR'
		END

		-- Check reinsuance desigination code to see if transaction applies to treaty

		IF NOT ISNULL(@REINSDESIGNATIONCODE1,'RD101') in ('RD101','RD102','RD103','RD106','RD107','RD108','RD109','RD110','RD111')
		BEGIN
			GOTO ALLOCATELOOP
		END
        
		IF ISNULL(@REINSDESIGNATIONCODE1,'RD101') in ('RD107','RD108') and ISNULL(@REINSDESIGNATIONCODE2,'GBLCS') not in ('GBLCS','HUKPR','HUKPU','HEUPR','HEUPU','HCPAP')
		BEGIN
			GOTO ALLOCATELOOP
		END
        
		IF ISNULL(@Occurrence_Limit_USD,0) = 0 and ISNULL(@Occurrence_Part_Of_USD,0) = 0 and @POLICY_SOURCE = 'OPENBOX'
		BEGIN
			SET @Occurrence_Limit_USD = @PLCY_EXPOSURE_USD
			SET @Occurrence_Part_Of_USD = @PLCY_LIMIT_USD
			SET @Occurrence_Attachment_USD = @PLCY_EXCESS_USD
			SET @Occurrence_Limit_Orig = @PLCY_EXPOSURE
			SET @Occurrence_Part_Of_Orig = @PLCY_LIMIT
			SET @Occurrence_Attachment_Orig = @PLCY_EXCESS
		END

		IF ISNULL(@Occurrence_Limit_USD,0) = 0 and ISNULL(@Occurrence_Part_Of_USD,0) = 0 and @POLICY_SOURCE = 'WEBSURE' and @AUDIT_NBR in ('11.91388',
			'11.92945',
			'11.98718',
			'11.99378',
			'11.98791',
			'11.99241',
			'11.98702',
			'11.98812',
			'11.114761',
			'11.112789',
			'11.115918',
			'11.120056',
			'11.120488',
			'11.121816',
			'11.122019',
			'11.121807',
			'11.122892',
			'-11.91388',
			'-11.92945',
			'-11.98718',
			'-11.99378',
			'-11.98791',
			'-11.99241',
			'-11.98702',
			'-11.98812',
			'11.1348185',
			'11.1348253',
			'11.1348148',
			'11.1348156',
			'11.1374375')
		BEGIN
			GOTO ALLOCATELOOP
		END

		IF ISNULL(@Occurrence_Limit_USD,0) = 0 and ISNULL(@Occurrence_Part_Of_USD,0) = 0 and @POLICY_SOURCE = 'WEBSURE' and 
		          @PLCY_NBR = 'AWCD00549/215923' and @AccountingPeriod in ('2018/05','2018/06')
		BEGIN
			GOTO ALLOCATELOOP
		END

		if @POLICY_SOURCE = 'WEBSURE' and @Occurrence_Attachment_USD is null
		BEGIN
			SET @Occurrence_Attachment_USD = 0
		END

		if @POLICY_SOURCE = 'WEBSURE' and @Occurrence_Attachment_orig is null
		BEGIN
			SET @Occurrence_Attachment_orig = 0
		END

		if @POLICY_SOURCE = 'WEBSURE' and @SIR_USD is null
		BEGIN
			SET @SIR_USD = 0
		END

		if @POLICY_SOURCE = 'WEBSURE' and @SIR_Orig is null
		BEGIN
			SET @SIR_Orig = 0
		END

		SET @v_aorta_premium = 0
		set @v_aorta_source = 0
		SET @v_aorta_reporting_period = NULL

		SELECT @v_aorta_reporting_period = AortaReportingPeriod
				FROM EDW_PREPROD.dbo.LOOKUP_BINDER_AORTA_MAPPING
				where PolicyNumber = @v_PLCY_NBR

		IF @v_aorta_reporting_period is null
		BEGIN
			SET @v_aorta_reporting_period = @policyeffdate
		END

		IF @POLICY_SOURCE = 'OPENBOX'
		BEGIN
			select @v_aorta_premium = isnull(sum(AWACPremiumGrossOriginalCurrency),0)
				FROM [EDW_PREPROD].[aorta].[InternationalRiskCasualty]
				  where [MasterPolicyRef] = @BINDER_MSTR_PLCY_NBR 
				  and [OriginalCurrencyCode] = @OriginalCurrencyCode
				  and FORMAT(reportingdate, 'MM-yyyy') = FORMAT(@v_aorta_reporting_period, 'MM-yyyy')		
				  and SectionClassRiskCode in (select riskcode from EDW_PREPROD.lloyds.TBL_LLYDS_RISKSPLITS where policynumber = @PLCY_NBR) 
		END

		IF @POLICY_SOURCE = 'OPENBOX' and @v_aorta_premium <> 0
		BEGIN
			set @v_aorta_source = 1
			GOTO ALLOCATE_CONT
		END

		IF @TXN_PROD_DEPT_CD = 'C3'
		BEGIN
			set @v_aorta_source = 2
			select @v_aorta_premium = isnull(sum(AWACPremiumGrossOriginalCurrency),0)
				FROM [EDW_PREPROD].[aorta].[InternationalRiskCasualty]
				  where [MasterPolicyRef] = @BINDER_MSTR_PLCY_NBR 
				  and [OriginalCurrencyCode] = @OriginalCurrencyCode
				  and FORMAT(reportingdate, 'MM-yyyy') = FORMAT(@v_aorta_reporting_period, 'MM-yyyy')		
				  and SectionClassRiskCode = 'GM' 
			GOTO ALLOCATE_CHECK_IF_AORTA_PREM_FOUND
		END

		IF @TRANSACTION_LINE_OF_BUSIN = 'C1T'
		BEGIN
			set @v_aorta_source = 3
			select @v_aorta_premium = isnull(sum(AWACPremiumGrossOriginalCurrency),0)
				FROM [EDW_PREPROD].[aorta].[InternationalRiskCasualty]
				  where [MasterPolicyRef] = @BINDER_MSTR_PLCY_NBR 
				  and [OriginalCurrencyCode] = @OriginalCurrencyCode
				  and FORMAT(reportingdate, 'MM-yyyy') = FORMAT(@v_aorta_reporting_period, 'MM-yyyy')		
				  and SectionClassRiskCode = 'W3' 
			GOTO ALLOCATE_CHECK_IF_AORTA_PREM_FOUND
		END

		IF @TRANSACTION_LINE_OF_BUSIN = 'C1EC'
		BEGIN
			set @v_aorta_source = 4
			select @v_aorta_premium = isnull(sum(AWACPremiumGrossOriginalCurrency),0)
				FROM [EDW_PREPROD].[aorta].[InternationalRiskCasualty]
				  where [MasterPolicyRef] = @BINDER_MSTR_PLCY_NBR 
				  and [OriginalCurrencyCode] = @OriginalCurrencyCode
				  and FORMAT(reportingdate, 'MM-yyyy') = FORMAT(@v_aorta_reporting_period, 'MM-yyyy')		
				  and SectionClassRiskCode = 'W4' 
			GOTO ALLOCATE_CHECK_IF_AORTA_PREM_FOUND
		END

		set @v_aorta_source = 5

		select @v_aorta_premium = isnull(sum(AWACPremiumGrossOriginalCurrency),0)
			FROM [EDW_PREPROD].[aorta].[InternationalRiskCasualty]
			  where [MasterPolicyRef] = @BINDER_MSTR_PLCY_NBR 
			  and [OriginalCurrencyCode] = @OriginalCurrencyCode
			  and FORMAT(reportingdate, 'MM-yyyy') = FORMAT(@v_aorta_reporting_period, 'MM-yyyy')		
			  and SectionClassRiskCode in ('NA','NC','ZZ') 

    ALLOCATE_CHECK_IF_AORTA_PREM_FOUND:

		IF @v_aorta_premium <> 0
		BEGIN
			GOTO ALLOCATE_CONT
		END

		IF @POLICY_SOURCE = 'OPENBOX'
		BEGIN
			select @v_aorta_premium = isnull(sum(AWACPremiumGrossOriginalCurrency),0)
				FROM [EDW_PREPROD].[aorta].[InternationalRiskErrorsAndOmissions]
				  where [MasterPolicyRef] = @BINDER_MSTR_PLCY_NBR 
				  and [OriginalCurrencyCode] = @OriginalCurrencyCode
				  and FORMAT(reportingdate, 'MM-yyyy') = FORMAT(@v_aorta_reporting_period, 'MM-yyyy')		
				  and SectionClassRiskCode in (select riskcode from EDW_PREPROD.lloyds.TBL_LLYDS_RISKSPLITS where policynumber = @PLCY_NBR) 
		END

		IF @POLICY_SOURCE = 'OPENBOX' and @v_aorta_premium <> 0
		BEGIN
			set @v_aorta_source = 6
			GOTO ALLOCATE_CONT
		END

		IF @TXN_PROD_DEPT_CD = 'C3'
		BEGIN
			set @v_aorta_source = 7
			select @v_aorta_premium = isnull(sum(AWACPremiumGrossOriginalCurrency),0)
				FROM [EDW_PREPROD].[aorta].[InternationalRiskErrorsAndOmissions]
				  where [MasterPolicyRef] = @BINDER_MSTR_PLCY_NBR 
				  and [OriginalCurrencyCode] = @OriginalCurrencyCode
				  and FORMAT(reportingdate, 'MM-yyyy') = FORMAT(@v_aorta_reporting_period, 'MM-yyyy')		
				  and SectionClassRiskCode = 'GM' 
			GOTO ALLOCATE_CONT
		END

		IF @TRANSACTION_LINE_OF_BUSIN = 'C1T'
		BEGIN
			set @v_aorta_source = 8
			select @v_aorta_premium = isnull(sum(AWACPremiumGrossOriginalCurrency),0)
				FROM [EDW_PREPROD].[aorta].[InternationalRiskErrorsAndOmissions]
				  where [MasterPolicyRef] = @BINDER_MSTR_PLCY_NBR 
				  and [OriginalCurrencyCode] = @OriginalCurrencyCode
				  and FORMAT(reportingdate, 'MM-yyyy') = FORMAT(@v_aorta_reporting_period, 'MM-yyyy')		
				  and SectionClassRiskCode = 'W3' 
			GOTO ALLOCATE_CONT
		END

		IF @TRANSACTION_LINE_OF_BUSIN = 'C1EC'
		BEGIN
			set @v_aorta_source = 9
			select @v_aorta_premium = isnull(sum(AWACPremiumGrossOriginalCurrency),0)
				FROM [EDW_PREPROD].[aorta].[InternationalRiskErrorsAndOmissions]
				  where [MasterPolicyRef] = @BINDER_MSTR_PLCY_NBR 
				  and [OriginalCurrencyCode] = @OriginalCurrencyCode
				  and FORMAT(reportingdate, 'MM-yyyy') = FORMAT(@v_aorta_reporting_period, 'MM-yyyy')		
				  and SectionClassRiskCode = 'W4' 
			GOTO ALLOCATE_CONT
		END

		set @v_aorta_source = 10

		select @v_aorta_premium = isnull(sum(AWACPremiumGrossOriginalCurrency),0)
			FROM [EDW_PREPROD].[aorta].[InternationalRiskErrorsAndOmissions]
			  where [MasterPolicyRef] = @BINDER_MSTR_PLCY_NBR 
			  and [OriginalCurrencyCode] = @OriginalCurrencyCode
			  and FORMAT(reportingdate, 'MM-yyyy') = FORMAT(@v_aorta_reporting_period, 'MM-yyyy')		
			  and SectionClassRiskCode = 'NA' 

    ALLOCATE_CONT:

		IF @v_aorta_premium = 0
		BEGIN
			set @v_aorta_source = 0
		END

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_BINDER_TRANSACTIONS
			(BINDER_MSTR_PLCY_NBR,CHILD_PLCY_NBR,poleffdate,AUDIT_NBR,STATSHEADERSEQ,StatsSecSeq,StatsAmtSeq,StatsPostingSeq,StatsLedgerSeq,AccountingPeriod,
			 treaty_id,transaction_prm_usd,OriginalCurrencyCode,transaction_prm_orig,aorta_prm_orig,TXN_PROD_DEPT_CD,TRANSACTION_LINE_OF_BUSIN,PolicySource,
			 FINANCIALS_EXCHANGE_RATE,LAYER1_CEiLING,LAYER2_CEiLING,LAYER3_CEiLING,LAYER4_CEiLING,aorta_source,Occurrence_Limit_USD,Occurrence_Part_Of_USD,
			 Occurrence_Attachment_USD,SIR_USD,Occurrence_Limit_Orig,Occurrence_Part_Of_Orig,Occurrence_Attachment_Orig,SIR_Orig,COVERAGE,REINSDESIGNATIONCODE2,
			 TransactionBranchGroup)
			VALUES (@BINDER_MSTR_PLCY_NBR,@PLCY_NBR,@policyeffdate,@AUDIT_NBR,@STATSHEADERSEQ,@StatsSecSeq,@StatsAmtSeq,@StatsPostingSeq,@StatsLedgerSeq,@AccountingPeriod,
			        @TREATY_ID,@AcctPremUSD,@OriginalCurrencyCode,@AcctPremOrig,@v_aorta_premium,@TXN_PROD_DEPT_CD,@TRANSACTION_LINE_OF_BUSIN,@POLICY_SOURCE,@ExchangeRate,
					@v_layer1_ceiling,@v_layer2_ceiling,@v_layer3_ceiling,@v_layer4_ceiling,@v_aorta_source,@Occurrence_Limit_USD,@Occurrence_Part_Of_USD,
					@Occurrence_Attachment_USD,@SIR_USD,@Occurrence_Limit_Orig,@Occurrence_Part_Of_Orig,@Occurrence_Attachment_Orig,@SIR_Orig,@COVERAGE,
					@REINSDESIGNATIONCODE2,@TransactionBranchGroup)
						
 		GOTO ALLOCATELOOP

    ALLOCATEFINISH:

		CLOSE reins_trx_cursor
		DEALLOCATE reins_trx_cursor
           
		drop table sandbox.dbo.binderchildsummary

		SELECT policysource
			  ,BINDER_MSTR_PLCY_NBR
			  ,CHILD_PLCY_NBR
			  ,poleffdate
			  ,treaty_id
			  ,LAYER1_CEiLING
			  ,LAYER2_CEiLING
			  ,LAYER3_CEiLING
			  ,LAYER4_CEiLING
			  ,aorta_source
			  ,TXN_PROD_DEPT_CD
			  ,TRANSACTION_LINE_OF_BUSIN
			  ,OriginalCurrencyCode
			  ,FINANCIALS_EXCHANGE_RATE
			  ,Occurrence_Limit_USD
			  ,Occurrence_Part_Of_USD
			  ,Occurrence_Attachment_USD
			  ,SIR_USD
			  ,Occurrence_Limit_Orig
			  ,Occurrence_Part_Of_Orig
			  ,Occurrence_Attachment_Orig
			  ,SIR_Orig
			  ,COVERAGE
			  ,REINSDESIGNATIONCODE2
			  ,TransactionBranchGroup
			  ,sum(transaction_prm_usd) as transaction_prm_usd
			  ,sum(transaction_prm_orig) as transaction_prm_orig
			  ,max(aorta_prm_orig) as aorta_prm_orig
		  into sandbox.dbo.binderchildsummary
		  FROM EDW_PREPROD.dbo.LOOKUP_TREATY_BINDER_TRANSACTIONS
		group by policysource
			  ,BINDER_MSTR_PLCY_NBR
			  ,CHILD_PLCY_NBR
			  ,poleffdate
			  ,treaty_id
			  ,LAYER1_CEiLING
			  ,LAYER2_CEiLING
			  ,LAYER3_CEiLING
			  ,LAYER4_CEiLING
			  ,aorta_source
			  ,TXN_PROD_DEPT_CD
			  ,TRANSACTION_LINE_OF_BUSIN
			  ,OriginalCurrencyCode
			  ,FINANCIALS_EXCHANGE_RATE
			  ,Occurrence_Limit_USD
			  ,Occurrence_Part_Of_USD
			  ,Occurrence_Attachment_USD
			  ,SIR_USD
			  ,Occurrence_Limit_Orig
			  ,Occurrence_Part_Of_Orig
			  ,Occurrence_Attachment_Orig
			  ,SIR_Orig
			  ,COVERAGE
			  ,REINSDESIGNATIONCODE2
			  ,TransactionBranchGroup
		order by 1,2,3

		drop table sandbox.dbo.binderchildsummary2

		SELECT policysource
			  ,BINDER_MSTR_PLCY_NBR
			  ,CHILD_PLCY_NBR
			  ,poleffdate
			  ,treaty_id
			  ,LAYER1_CEiLING
			  ,LAYER2_CEiLING
			  ,LAYER3_CEiLING
			  ,LAYER4_CEiLING
			  ,aorta_source
			  ,TXN_PROD_DEPT_CD
			  ,TRANSACTION_LINE_OF_BUSIN
			  ,OriginalCurrencyCode
			  ,Occurrence_Limit_USD
			  ,Occurrence_Part_Of_USD
			  ,Occurrence_Attachment_USD
			  ,SIR_USD
			  ,Occurrence_Limit_Orig
			  ,Occurrence_Part_Of_Orig
			  ,Occurrence_Attachment_Orig
			  ,SIR_Orig
			  ,COVERAGE
			  ,REINSDESIGNATIONCODE2
			  ,TransactionBranchGroup
			  ,sum(transaction_prm_usd) as transaction_prm_usd
			  ,sum(transaction_prm_orig) as transaction_prm_orig
			  ,max(aorta_prm_orig) as aorta_prm_orig
		  into sandbox.dbo.binderchildsummary2
		  FROM EDW_PREPROD.dbo.LOOKUP_TREATY_BINDER_TRANSACTIONS
		group by policysource
			  ,BINDER_MSTR_PLCY_NBR
			  ,CHILD_PLCY_NBR
			  ,poleffdate
			  ,treaty_id
			  ,LAYER1_CEiLING
			  ,LAYER2_CEiLING
			  ,LAYER3_CEiLING
			  ,LAYER4_CEiLING
			  ,aorta_source
			  ,TXN_PROD_DEPT_CD
			  ,TRANSACTION_LINE_OF_BUSIN
			  ,OriginalCurrencyCode
			  ,Occurrence_Limit_USD
			  ,Occurrence_Part_Of_USD
			  ,Occurrence_Attachment_USD
			  ,SIR_USD
			  ,Occurrence_Limit_Orig
			  ,Occurrence_Part_Of_Orig
			  ,Occurrence_Attachment_Orig
			  ,SIR_Orig
			  ,COVERAGE
			  ,REINSDESIGNATIONCODE2
			  ,TransactionBranchGroup
		order by 1,2,3

    ENDPROC:

			/*Gather info for etl_controller*/
			
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
        SELECT @v_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

            /*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id							
						
        --COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading destination_table_name between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

			/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id

			/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

