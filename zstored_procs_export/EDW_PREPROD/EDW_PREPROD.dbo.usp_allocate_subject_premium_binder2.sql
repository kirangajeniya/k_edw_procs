-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_allocate_subject_premium_binder2


CREATE PROCEDURE dbo.usp_allocate_subject_premium_binder2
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
        @v_log_message VARCHAR(4000) ,
        @v_trx_being_processed varchar(255) ,
        @v_layer1_ceiling AS NUMERIC(18,0) ,
        @v_layer2_ceiling AS NUMERIC(18,0) ,
        @v_layer3_ceiling AS NUMERIC(18,0) ,
        @v_layer4_ceiling AS NUMERIC(18,0) ,
        @v_diff_pct float ,
        @v_BINDER_MSTR_PLCY_NBR AS VARCHAR(75) ,
        @v_CHILD_MSTR_PLCY_NBR AS VARCHAR(75) ,
		@v_aorta_reporting_period datetime ,
        @v_prod_dept_code AS varchar(30) ,
        @v_lob_code AS varchar(255) ,
        @v_gc_alloc_coverage as varchar(10) ,
        @v_table_id INT ,
        @v_exposure_name AS varchar(20) ,
        @v_exposure_value numeric(18,0) ,
        @v_ceiling1_plus_att_ret_limit decimal(38,9) ,
        @v_ceiling2_plus_att_ret_limit decimal(38,9) ,
        @v_ceiling3_plus_att_ret_limit decimal(38,9) ,
        @v_limit_plus_att_ret_limit decimal(38,9) ,
        @v_att_ret_limit decimal(38,9) ,
        @v_ceiling1_plus_att_ret_ilf decimal(13,9) ,
        @v_ceiling2_plus_att_ret_ilf decimal(13,9) ,
        @v_ceiling3_plus_att_ret_ilf decimal(13,9) ,
        @v_limit_plus_att_ret_ilf decimal(13,9) ,
        @v_att_ret_ilf decimal(13,9) ,
        @v_ilf_pct_numerator decimal(13,9) ,
        @v_ilf_pct_denominator decimal(13,9) ,
        @v_ilf_pct decimal(21,17) ,
        @v_layer1_premium_usd money ,
        @v_layer2_premium_usd money ,
        @v_layer3_premium_usd money ,
        @v_layer4_premium_usd money ,
        @v_layer1_premium_orig money ,
        @v_layer2_premium_orig money ,
        @v_layer3_premium_orig money ,
        @v_layer4_premium_orig money ,
        @v_save_AcctPremUSD as money ,
        @v_save_AcctPremOrig as money ,
        @v_save_Occurrence_Limit_USD decimal(20,2) ,
        @v_save_Occurrence_Part_Of_USD decimal(20,2) ,
        @v_save_Occurrence_Attachment_USD decimal(20,2) ,
        @v_save_SIR_USD decimal(20,2) ,
        @v_save_Occurrence_Limit_Orig decimal(20,2) ,
        @v_save_Occurrence_Part_Of_Orig decimal(20,2) ,
        @v_save_Occurrence_Attachment_Orig decimal(20,2) ,
        @v_save_SIR_Orig decimal(20,2) ,
		@v_aorta_alloc_switch varchar(1) ,
		@v_aorta_AcctPremUSD as money ,
		@v_aorta_AcctPremOrig as money ,
        @v_aorta_layer1_premium_usd money ,
        @v_aorta_layer2_premium_usd money ,
        @v_aorta_layer3_premium_usd money ,
        @v_aorta_layer4_premium_usd money ,
        @v_aorta_layer1_premium_orig money ,
        @v_aorta_layer2_premium_orig money ,
        @v_aorta_layer3_premium_orig money ,
        @v_aorta_layer4_premium_orig money

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
				
		truncate table EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM_BINDER

		/******************************************************************************************************************
		Declare cursor to get the transactions to allocate binders
		*******************************************************************************************************************/


		DECLARE @BINDER_MSTR_PLCY_NBR AS VARCHAR(75) ,
		    @CHILD_PLCY_NBR AS VARCHAR(75) ,
		    @poleffdate as datetime ,
		    @AortaReportingPeriod as datetime ,
		    @TREATY_ID AS INT ,
		    @TXN_PROD_DEPT_CD AS VARCHAR(10) ,
		    @TRANSACTION_LINE_OF_BUSIN AS VARCHAR(10) ,
		    @lob_name AS VARCHAR(255) ,
		    @OriginalCurrencyCode AS VARCHAR(255) ,
		    @ExchangeRate decimal(38,15) ,
		    @AcctPremUSD as money ,
		    @AcctPremOrig as money ,
		    @aorta_prm_orig as money ,
		    @LAYER1_CEILING AS NUMERIC(18,0) ,
		    @LAYER2_CEILING AS NUMERIC(18,0) ,
		    @LAYER3_CEILING AS NUMERIC(18,0) ,
		    @LAYER4_CEILING AS NUMERIC(18,0) ,
		    @aorta_source AS tinyint ,
		    @Occurrence_Limit_USD decimal(20,2) ,
		    @Occurrence_Part_Of_USD decimal(20,2) ,
		    @Occurrence_Attachment_USD decimal(20,2) ,
		    @SIR_USD decimal(20,2) ,
		    @Occurrence_Limit_Orig decimal(20,2) ,
		    @Occurrence_Part_Of_Orig decimal(20,2) ,
		    @Occurrence_Attachment_Orig decimal(20,2) ,
		    @SIR_Orig decimal(20,2) ,
		    @COVERAGE as varchar(10) ,
		    @REINSDESIGNATIONCODE1 AS VARCHAR(10) ,
		    @REINSDESIGNATIONCODE2 AS VARCHAR(10) ,
		    @TransactionBranchGroup AS VARCHAR(255) ,
		    @DeclarationRef AS VARCHAR(50) ,
		    @InsuredName AS VARCHAR(1024) ,
		    @SectionClassRiskCode AS VARCHAR(50) ,
            @ELLimitOriginalCurrency AS decimal(32,8) ,
            @ELExcessoriginalCurrency AS decimal(32,8) ,
            @ELDeductibleOriginalCurrency AS decimal(32,8) ,
            @PLLimitOriginalCurrency AS decimal(32,8) ,
            @PLExcessoriginalCurrency AS decimal(32,8) ,
            @PLDeductibleOriginalCurrency AS decimal(32,8) ,
            @GLLimitOriginalCurrency AS decimal(32,8) ,
            @GLExcessoriginalCurrency AS decimal(32,8) ,
            @GLDeductibleOriginalCurrency AS decimal(32,8) ,
            @AWACPremiumGrossOriginalCurrency AS decimal(32,8)

		DECLARE reins_trx_cursor CURSOR
		FOR
			SELECT be.BINDER_MSTR_PLCY_NBR
				  ,be.CHILD_PLCY_NBR
				  ,be.poleffdate
				  ,am.AortaReportingPeriod
				  ,be.treaty_id
				  ,be.TXN_PROD_DEPT_CD
				  ,be.TRANSACTION_LINE_OF_BUSIN
				  ,lob.BE_NAME as lob_name
				  ,be.OriginalCurrencyCode
				  ,be.FINANCIALS_EXCHANGE_RATE
				  ,be.transaction_prm_usd
				  ,be.transaction_prm_orig
				  ,be.aorta_prm_orig
				  ,be.LAYER1_CEiLING
				  ,be.LAYER2_CEiLING
				  ,be.LAYER3_CEiLING
				  ,be.LAYER4_CEiLING
				  ,be.aorta_source
				  ,be.Occurrence_Limit_USD
				  ,be.Occurrence_Part_Of_USD
				  ,be.Occurrence_Attachment_USD
				  ,be.SIR_USD
				  ,be.Occurrence_Limit_Orig
				  ,be.Occurrence_Part_Of_Orig
				  ,be.Occurrence_Attachment_Orig
				  ,be.SIR_Orig
				  ,be.COVERAGE
				  ,be.REINSDESIGNATIONCODE2
				  ,be.TransactionBranchGroup
			  FROM Sandbox.dbo.binderchildsummary be
			  inner join EDW_PREPROD.dbo.ATT_PLCY_LOB lob on be.TRANSACTION_LINE_OF_BUSIN = lob.PLCY_LOB_CD and lob.end_date = '12/31/9999'
			  left outer join EDW_PREPROD.dbo.LOOKUP_BINDER_AORTA_MAPPING am on am.PolicyNumber = be.CHILD_PLCY_NBR
			  where be.transaction_prm_orig <> 0
			  order by 3,2
			  
		OPEN reins_trx_cursor

    ALLOCATELOOP:

		FETCH NEXT FROM reins_trx_cursor INTO @BINDER_MSTR_PLCY_NBR, @CHILD_PLCY_NBR, @poleffdate, @AortaReportingPeriod, @treaty_id,
                                              @TXN_PROD_DEPT_CD, @TRANSACTION_LINE_OF_BUSIN, @lob_name, @OriginalCurrencyCode,
                                              @ExchangeRate, @AcctPremUSD, @AcctPremOrig, @aorta_prm_orig,
                                              @LAYER1_CEILING, @LAYER2_CEILING, @LAYER3_CEILING, @LAYER4_CEILING, @aorta_source,
                                              @Occurrence_Limit_USD, @Occurrence_Part_Of_USD, @Occurrence_Attachment_USD, @SIR_USD,
                                              @Occurrence_Limit_Orig, @Occurrence_Part_Of_Orig, @Occurrence_Attachment_Orig, @SIR_Orig,
                                              @COVERAGE, @REINSDESIGNATIONCODE2, @TransactionBranchGroup
                                         
		IF @@FETCH_STATUS <> 0 GOTO ALLOCATEFINISH
        
		SET @v_trx_being_processed = @BINDER_MSTR_PLCY_NBR + '-' + @CHILD_PLCY_NBR
        
		SET @v_layer1_ceiling = ISNULL(@LAYER1_CEILING,0)
		SET @v_layer2_ceiling = ISNULL(@LAYER2_CEILING,0)
		SET @v_layer3_ceiling = ISNULL(@LAYER3_CEILING,0)
		SET @v_layer4_ceiling = ISNULL(@LAYER4_CEILING,0)
        
		SET @v_BINDER_MSTR_PLCY_NBR = @BINDER_MSTR_PLCY_NBR
		SET @v_CHILD_MSTR_PLCY_NBR = @CHILD_PLCY_NBR
		SET @v_prod_dept_code = @TXN_PROD_DEPT_CD
		SET @v_lob_code = @TRANSACTION_LINE_OF_BUSIN
		SET @v_aorta_alloc_switch = 'N'

		if @aorta_prm_orig = 0
		BEGIN
			GOTO ALLOCATE_GBLCS_TRX
		END

		if @aorta_source <> 1
		BEGIN
			GOTO ALLOCATE_GBLCS_TRX
		END

		set @v_diff_pct = (@AcctPremOrig - @aorta_prm_orig) / @aorta_prm_orig

		if abs(@v_diff_pct) > .1
		BEGIN
			GOTO ALLOCATE_GBLCS_TRX
		END

        SET @v_save_AcctPremUSD = @AcctPremUSD
        SET @v_save_AcctPremOrig = @AcctPremOrig
        SET @v_save_Occurrence_Limit_USD = @Occurrence_Limit_USD
        SET @v_save_Occurrence_Part_Of_USD = @Occurrence_Part_Of_USD
        SET @v_save_Occurrence_Attachment_USD = @Occurrence_Attachment_USD
        SET @v_save_SIR_USD = @SIR_USD
        SET @v_save_Occurrence_Limit_Orig = @Occurrence_Limit_Orig
        SET @v_save_Occurrence_Part_Of_Orig = @Occurrence_Part_Of_Orig
        SET @v_save_Occurrence_Attachment_Orig = @Occurrence_Attachment_Orig
        SET @v_save_SIR_Orig = @SIR_Orig
		SET @v_aorta_alloc_switch = 'Y'

		SET @v_aorta_AcctPremUSD = 0
		SET @v_aorta_AcctPremOrig = 0
        SET @v_aorta_layer1_premium_usd = 0
        SET @v_aorta_layer2_premium_usd = 0
        SET @v_aorta_layer3_premium_usd = 0
        SET @v_aorta_layer4_premium_usd = 0
        SET @v_aorta_layer1_premium_orig = 0
        SET @v_aorta_layer2_premium_orig = 0
        SET @v_aorta_layer3_premium_orig = 0
        SET @v_aorta_layer4_premium_orig = 0

		SET @v_aorta_reporting_period = @AortaReportingPeriod

		IF @v_aorta_reporting_period is null
		BEGIN
			SET @v_aorta_reporting_period = @poleffdate
		END

		DECLARE reins_aorta_cursor CURSOR
		FOR
			select DeclarationRef
			      ,InsuredName
				  ,SectionClassRiskCode
				  ,ELLimitOriginalCurrency
				  ,ELExcessoriginalCurrency
				  ,ELDeductibleOriginalCurrency
				  ,PLLimitOriginalCurrency
				  ,PLExcessOriginalCurrency
				  ,PLDeductibleOriginalCurrency
				  ,GLLimitOriginalCurrency
				  ,GLExcessOriginalCurrency
				  ,GLDeductibleOriginalCurrency
				  ,isnull(AWACPremiumGrossOriginalCurrency,0) as AWACPremiumGrossOriginalCurrency
				FROM EDW_PREPROD.aorta.InternationalRiskCasualty
				  where MasterPolicyRef = @v_BINDER_MSTR_PLCY_NBR 
				  and OriginalCurrencyCode = @OriginalCurrencyCode
				  and FORMAT(reportingdate, 'MM-yyyy') = FORMAT(@v_aorta_reporting_period, 'MM-yyyy')		
				  and SectionClassRiskCode in (select riskcode from EDW_PREPROD.lloyds.TBL_LLYDS_RISKSPLITS where policynumber = @v_CHILD_MSTR_PLCY_NBR) 
			  
		OPEN reins_aorta_cursor

    ALLOCATEAORTALOOP:

		FETCH NEXT FROM reins_aorta_cursor INTO @DeclarationRef, @InsuredName, @SectionClassRiskCode, 
		                                        @ELLimitOriginalCurrency, @ELExcessoriginalCurrency, @ELDeductibleOriginalCurrency,
		                                        @PLLimitOriginalCurrency, @PLExcessoriginalCurrency, @PLDeductibleOriginalCurrency,
		                                        @GLLimitOriginalCurrency, @GLExcessoriginalCurrency, @GLDeductibleOriginalCurrency,
		                                        @AWACPremiumGrossOriginalCurrency
                                         
		IF @@FETCH_STATUS <> 0 GOTO ALLOCATEAORTAFINISH

        set @AcctPremOrig = round(@AWACPremiumGrossOriginalCurrency, 2)
		set @AcctPremUSD = round(@AWACPremiumGrossOriginalCurrency / @ExchangeRate, 2)

		if @GLLimitOriginalCurrency <> 0
		BEGIN
			SET @Occurrence_Limit_Orig = round(@GLLimitOriginalCurrency,2)
			SET @Occurrence_Part_Of_Orig = round(@GLLimitOriginalCurrency,2)
			SET @Occurrence_Attachment_Orig = round(@GLExcessoriginalCurrency,2)
			SET @SIR_Orig = round(@GLDeductibleOriginalCurrency,2)
			SET @Occurrence_Limit_USD = round(@GLLimitOriginalCurrency / @ExchangeRate, 2)
			SET @Occurrence_Part_Of_USD =round( @GLLimitOriginalCurrency / @ExchangeRate, 2)
			SET @Occurrence_Attachment_USD = round(@GLExcessoriginalCurrency / @ExchangeRate, 2)
			SET @SIR_USD = round(@GLDeductibleOriginalCurrency / @ExchangeRate, 2)
			GOTO ALLOCATE_GBLCS_TRX
		END

		if @PLLimitOriginalCurrency <> 0
		BEGIN
			SET @Occurrence_Limit_Orig = round(@PLLimitOriginalCurrency, 2)
			SET @Occurrence_Part_Of_Orig = round(@PLLimitOriginalCurrency, 2)
			SET @Occurrence_Attachment_Orig = round(@PLExcessoriginalCurrency, 2)
			SET @SIR_Orig = round(@PLDeductibleOriginalCurrency, 2)
			SET @Occurrence_Limit_USD = round(@PLLimitOriginalCurrency / @ExchangeRate, 2)
			SET @Occurrence_Part_Of_USD = round(@PLLimitOriginalCurrency / @ExchangeRate, 2)
			SET @Occurrence_Attachment_USD = round(@PLExcessoriginalCurrency / @ExchangeRate, 2)
			SET @SIR_USD = round(@PLDeductibleOriginalCurrency / @ExchangeRate, 2)
			GOTO ALLOCATE_GBLCS_TRX
		END

		if @ELLimitOriginalCurrency <> 0
		BEGIN
			SET @Occurrence_Limit_Orig = round(@ELLimitOriginalCurrency, 2)
			SET @Occurrence_Part_Of_Orig = round(@ELLimitOriginalCurrency, 2)
			SET @Occurrence_Attachment_Orig = round(@ELExcessoriginalCurrency, 2)
			SET @SIR_Orig = round(@ELDeductibleOriginalCurrency, 2)
			SET @Occurrence_Limit_USD = round(@ELLimitOriginalCurrency / @ExchangeRate, 2)
			SET @Occurrence_Part_Of_USD = round(@ELLimitOriginalCurrency / @ExchangeRate, 2)
			SET @Occurrence_Attachment_USD = round(@ELExcessoriginalCurrency / @ExchangeRate, 2)
			SET @SIR_USD = round(@ELDeductibleOriginalCurrency / @ExchangeRate, 2)
			GOTO ALLOCATE_GBLCS_TRX
		END

		GOTO ALLOCATEAORTALOOP 
        
    ALLOCATEAORTAFINISH:

		CLOSE reins_aorta_cursor
		DEALLOCATE reins_aorta_cursor
           
		IF @v_aorta_AcctPremUSD = @v_save_AcctPremUSD and
		   @v_aorta_AcctPremOrig = @v_save_AcctPremOrig
		BEGIN
			SET @v_aorta_alloc_switch = 'E'
			GOTO ALLOCATEINSERT
		END

		IF @v_aorta_AcctPremOrig = @v_save_AcctPremOrig
			BEGIN
				SET @v_aorta_alloc_switch = 'U'
			END
		ELSE
			BEGIN
				SET @v_aorta_alloc_switch = 'O'
			END
	
        SET @AcctPremUSD = @v_save_AcctPremUSD - @v_aorta_AcctPremUSD
        SET @AcctPremOrig = @v_save_AcctPremOrig - @v_aorta_AcctPremOrig
        SET @Occurrence_Limit_USD = @v_save_Occurrence_Limit_USD
        SET @Occurrence_Part_Of_USD = @v_save_Occurrence_Part_Of_USD 
        SET @Occurrence_Attachment_USD = @v_save_Occurrence_Attachment_USD
        SET @SIR_USD = @v_save_SIR_USD
        SET @Occurrence_Limit_Orig = @v_save_Occurrence_Limit_Orig
        SET @Occurrence_Part_Of_Orig = @v_save_Occurrence_Part_Of_Orig
        SET @Occurrence_Attachment_Orig = @v_save_Occurrence_Attachment_Orig
        SET @SIR_Orig = @v_save_SIR_Orig

    ALLOCATE_GBLCS_TRX:

		SET @v_layer1_premium_usd = @AcctPremUSD
		SET @v_layer1_premium_orig = @AcctPremOrig

		SET @v_layer2_premium_usd = 0
		SET @v_layer3_premium_usd = 0
		SET @v_layer4_premium_usd = 0
		SET @v_layer2_premium_orig = 0
		SET @v_layer3_premium_orig = 0
		SET @v_layer4_premium_orig = 0

		IF ISNULL(@Occurrence_Limit_USD,0) = 0
		BEGIN
			SET @v_log_message = 'Invalid Occurrence_Limit_USD: ' + convert(varchar(40),ISNULL(@Occurrence_Limit_USD,0))
			GOTO ALLOCATEWRITELOG
		END
		
		IF ISNULL(@Occurrence_Part_Of_USD,0) = 0
		BEGIN
			SET @Occurrence_Part_Of_USD = @Occurrence_Limit_USD
		END

		IF @Occurrence_Limit_USD > @Occurrence_Part_Of_USD
		BEGIN
			SET @v_log_message = 'Occurrence_Limit_USD > Occurrence_Part_Of_USD: ' + convert(varchar(40),@Occurrence_Limit_USD) + ' - ' + convert(varchar(40),@Occurrence_Part_Of_USD)
			GOTO ALLOCATEWRITELOG
		END
		
		-- For General Casualty policies - only allocate policies attaching at < $5M GBP if issuing currency is GBP
		if @v_prod_dept_code = 'C1' and @v_lob_code like 'C1%' and @OriginalCurrencyCode = 'GBP' and @Occurrence_Attachment_orig >= 5000000
		BEGIN
			GOTO ALLOCATEINSERT
		END

		-- For General Casualty policies - only allocate policies attaching at < $10M EUR if issuing currency is EUR
		if @v_prod_dept_code = 'C1' and @v_lob_code like 'C1%' and @OriginalCurrencyCode = 'EUR' and @Occurrence_Attachment_orig >= 10000000
		BEGIN
			GOTO ALLOCATEINSERT
		END

		-- For General Casualty policies - only allocate policies attaching at < $10M USD if issuing currency is not GBP or EUR
		if @v_prod_dept_code = 'C1' and @v_lob_code like 'C1%' and @OriginalCurrencyCode not in ('GBP','EUR') and @Occurrence_Attachment_USD >= 10000000
		BEGIN
			GOTO ALLOCATEINSERT
		END
		
		-- For Websure General Casualty policies - only allocate policies attaching at < $5M GBP if issuing currency is GBP
		if @v_prod_dept_code = 'CD' and @OriginalCurrencyCode = 'GBP' and @Occurrence_Attachment_orig >= 5000000
		BEGIN
			GOTO ALLOCATEINSERT
		END

		-- For Websure General Casualty policies - only allocate policies attaching at < $10M EUR if issuing currency is EUR
		if @v_prod_dept_code = 'CD' and @OriginalCurrencyCode = 'EUR' and @Occurrence_Attachment_orig >= 10000000
		BEGIN
			GOTO ALLOCATEINSERT
		END

		-- For Websure General Casualty policies - only allocate policies attaching at < $10M USD if issuing currency is not GBP or EUR
		if @v_prod_dept_code = 'CD' and @OriginalCurrencyCode not in ('GBP','EUR') and @Occurrence_Attachment_USD >= 10000000
		BEGIN
			GOTO ALLOCATEINSERT
		END
		
		IF @Occurrence_Limit_USD <> @Occurrence_Part_Of_USD
		BEGIN
			SET @v_layer1_ceiling = round(@v_layer1_ceiling / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD),0)
			SET @v_layer2_ceiling = round(@v_layer2_ceiling / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD),0)
			SET @v_layer3_ceiling = round(@v_layer3_ceiling / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD),0)
			SET @v_layer4_ceiling = round(@v_layer4_ceiling / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD),0)
		END
		
		-- For Environmental policies - $5M xs $5M attach to the treaty for the 2013 & 2014 treaties, 2015 treaty is same for all C1
		if @v_prod_dept_code = 'C1' and @v_lob_code not like 'C1%' and @TREATY_ID < 150
		BEGIN
			SET @v_layer1_ceiling = 5000000 / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD)
			SET @v_layer2_ceiling = 10000000 / (@Occurrence_Limit_USD / @Occurrence_Part_Of_USD)
		END
		
		IF @Occurrence_Part_Of_USD <= @v_layer1_ceiling
		BEGIN
			GOTO ALLOCATEINSERT
		END

		set @v_gc_alloc_coverage = @COVERAGE

		if @v_prod_dept_code = 'C3' and @TransactionBranchGroup = 'Asia'
		BEGIN
			set @v_gc_alloc_coverage = 'ASIA'
		END

		if @v_prod_dept_code = 'C3' and @TransactionBranchGroup = 'Europe'
		BEGIN
			set @v_gc_alloc_coverage = @REINSDESIGNATIONCODE2
		END

		set @v_table_id = EDW_PREPROD.dbo.lookup_ilf_table_id(@TREATY_ID, @v_prod_dept_code, @v_lob_code, @v_gc_alloc_coverage)

		if @v_table_id is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf table for treaty: ' + cast(@TREATY_ID as varchar(5))
			GOTO ALLOCATEWRITELOG
		END

		SET @v_ceiling1_plus_att_ret_limit = @v_layer1_ceiling + @Occurrence_Attachment_USD + @SIR_USD

		if @v_layer2_ceiling = 0 or @v_layer2_ceiling >= 999999999999999
			BEGIN
				SET @v_ceiling2_plus_att_ret_limit = 0
			END
		ELSE
			BEGIN
				SET @v_ceiling2_plus_att_ret_limit = @v_layer2_ceiling + @Occurrence_Attachment_USD + @SIR_USD
			END
		
		if @v_layer3_ceiling = 0 or @v_layer3_ceiling >= 999999999999999
			BEGIN
				SET @v_ceiling3_plus_att_ret_limit = 0
			END
		ELSE
			BEGIN
				SET @v_ceiling3_plus_att_ret_limit = @v_layer3_ceiling + @Occurrence_Attachment_USD + @SIR_USD
			END
		
		SET @v_limit_plus_att_ret_limit = @Occurrence_Part_Of_USD + @Occurrence_Attachment_USD + @SIR_USD
		SET @v_att_ret_limit = @Occurrence_Attachment_USD + @SIR_USD

		SET @v_ceiling1_plus_att_ret_ilf = NULL
		SET @v_ceiling2_plus_att_ret_ilf = NULL
		SET @v_ceiling3_plus_att_ret_ilf = NULL
		SET @v_limit_plus_att_ret_ilf = NULL
		SET @v_att_ret_ilf = NULL
		
		if @v_prod_dept_code = 'C1' and @v_lob_code like 'C1%'
		BEGIN
			SET @v_ceiling1_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_ceiling1_plus_att_ret_limit)
			SET @v_ceiling2_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_ceiling2_plus_att_ret_limit)
			SET @v_ceiling3_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_ceiling3_plus_att_ret_limit)
			SET @v_limit_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_limit_plus_att_ret_limit)
			SET @v_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_att_ret_limit)
		END

		if @v_prod_dept_code = 'C1' and @v_lob_code not like 'C1%'
		BEGIN
			SET @v_exposure_value = NULL
			SELECT @v_exposure_value = ISNULL(Revenue_US,0) + ISNULL(Revenue_ROW,0)
				FROM EDW_PREPROD.dbo.LOOKUP_POLICY_SPECIFIC_REVENUE
				where PolicyNumber = @v_CHILD_MSTR_PLCY_NBR
			IF @v_exposure_value is null
				BEGIN
					IF @v_CHILD_MSTR_PLCY_NBR in ('C020423/001','P07095F18B')
						BEGIN
							SET @v_exposure_value = 50000001
						END
					ELSE
						BEGIN
							SET @v_log_message = 'Unable to find total revenues for policy: ' + @v_CHILD_MSTR_PLCY_NBR
							GOTO ALLOCATEWRITELOG
						END
				END
			SET @v_ceiling1_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,'Revenues',@v_exposure_value,@v_ceiling1_plus_att_ret_limit)
			SET @v_ceiling2_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,'Revenues',@v_exposure_value,@v_ceiling2_plus_att_ret_limit)
			SET @v_ceiling3_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,'Revenues',@v_exposure_value,@v_ceiling3_plus_att_ret_limit)
			SET @v_limit_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,'Revenues',@v_exposure_value,@v_limit_plus_att_ret_limit)
			SET @v_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_curve(@v_table_id,'Revenues',@v_exposure_value,@v_att_ret_limit)
		END

		if @v_prod_dept_code = 'C3'
		BEGIN
			SET @v_ceiling1_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_normsdist(@v_table_id,@v_ceiling1_plus_att_ret_limit)
			SET @v_ceiling2_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_normsdist(@v_table_id,@v_ceiling2_plus_att_ret_limit)
			SET @v_ceiling3_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_normsdist(@v_table_id,@v_ceiling3_plus_att_ret_limit)
			SET @v_limit_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_normsdist(@v_table_id,@v_limit_plus_att_ret_limit)
			SET @v_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_normsdist(@v_table_id,@v_att_ret_limit)
		END

		if @v_prod_dept_code = 'CD'
		BEGIN
			SET @v_ceiling1_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_ceiling1_plus_att_ret_limit)
			SET @v_ceiling2_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_ceiling2_plus_att_ret_limit)
			SET @v_ceiling3_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_ceiling3_plus_att_ret_limit)
			SET @v_limit_plus_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_limit_plus_att_ret_limit)
			SET @v_att_ret_ilf = EDW_PREPROD.dbo.get_ilf_las(@v_table_id,NULL,@v_att_ret_limit)
		END

		if @v_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-5 limit: ' + convert(varchar(40),@v_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_limit_plus_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-6 limit: ' + convert(varchar(40),@v_limit_plus_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_ceiling1_plus_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-7 limit: ' + convert(varchar(40),@v_ceiling1_plus_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_ceiling2_plus_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-8 limit: ' + convert(varchar(40),@v_ceiling2_plus_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

		if @v_ceiling3_plus_att_ret_ilf is null
		BEGIN
			SET @v_log_message = 'Unable to find ilf-9 limit: ' + convert(varchar(40),@v_ceiling3_plus_att_ret_limit)
			GOTO ALLOCATEWRITELOG
		END

    ALLOCATEUSINGILFS:

		SET @v_ilf_pct_numerator = @v_ceiling1_plus_att_ret_ilf - @v_att_ret_ilf
		SET @v_ilf_pct_denominator = @v_limit_plus_att_ret_ilf - @v_att_ret_ilf
		SET @v_ilf_pct = @v_ilf_pct_numerator / convert(float,@v_ilf_pct_denominator)
		
		SET @v_layer1_premium_usd = Round(@AcctPremUSD * @v_ilf_pct,2)
		SET @v_layer1_premium_orig = Round(@AcctPremOrig * @v_ilf_pct,2)

		IF @Occurrence_Part_Of_USD <= @v_layer2_ceiling
		BEGIN
			SET @v_layer2_premium_usd = @AcctPremUSD - @v_layer1_premium_usd
			SET @v_layer2_premium_orig = @AcctPremOrig - @v_layer1_premium_orig
			GOTO ALLOCATEINSERT
		END

		SET @v_ilf_pct_numerator = @v_ceiling2_plus_att_ret_ilf - @v_ceiling1_plus_att_ret_ilf
		SET @v_ilf_pct_denominator = @v_limit_plus_att_ret_ilf - @v_att_ret_ilf
		SET @v_ilf_pct = @v_ilf_pct_numerator / convert(float,@v_ilf_pct_denominator)
		
		SET @v_layer2_premium_usd = Round(@AcctPremUSD * @v_ilf_pct,2)
		SET @v_layer2_premium_orig = Round(@AcctPremOrig * @v_ilf_pct,2)

		IF @Occurrence_Part_Of_USD <= @v_layer3_ceiling
		BEGIN
			SET @v_layer3_premium_usd = @AcctPremUSD - @v_layer1_premium_usd - @v_layer2_premium_usd
			SET @v_layer3_premium_orig = @AcctPremOrig - @v_layer1_premium_orig - @v_layer2_premium_orig
			GOTO ALLOCATEINSERT
		END

		SET @v_ilf_pct_numerator = @v_ceiling3_plus_att_ret_ilf - @v_ceiling2_plus_att_ret_ilf
		SET @v_ilf_pct_denominator = @v_limit_plus_att_ret_ilf - @v_att_ret_ilf
		SET @v_ilf_pct = @v_ilf_pct_numerator / convert(float,@v_ilf_pct_denominator)
		
		SET @v_layer3_premium_usd = Round(@AcctPremUSD * @v_ilf_pct,2)
		SET @v_layer3_premium_orig = Round(@AcctPremOrig * @v_ilf_pct,2)

		SET @v_layer4_premium_usd = @AcctPremUSD - @v_layer1_premium_usd - @v_layer2_premium_usd - @v_layer3_premium_usd
		SET @v_layer4_premium_orig = @AcctPremOrig - @v_layer1_premium_orig - @v_layer2_premium_orig - @v_layer3_premium_orig

    ALLOCATEINSERT:

		IF @v_aorta_alloc_switch in ('Y','O','U')
		BEGIN
			SET @v_aorta_AcctPremUSD = @v_aorta_AcctPremUSD + @AcctPremUSD
			SET @v_aorta_AcctPremOrig = @v_aorta_AcctPremOrig + @AcctPremOrig
			SET @v_aorta_layer1_premium_usd = @v_aorta_layer1_premium_usd + @v_layer1_premium_usd
			SET @v_aorta_layer2_premium_usd = @v_aorta_layer2_premium_usd + @v_layer2_premium_usd
			SET @v_aorta_layer3_premium_usd = @v_aorta_layer3_premium_usd + @v_layer3_premium_usd
			SET @v_aorta_layer4_premium_usd = @v_aorta_layer4_premium_usd + @v_layer4_premium_usd
			SET @v_aorta_layer1_premium_orig = @v_aorta_layer1_premium_orig + @v_layer1_premium_orig
			SET @v_aorta_layer2_premium_orig = @v_aorta_layer2_premium_orig + @v_layer2_premium_orig
			SET @v_aorta_layer3_premium_orig = @v_aorta_layer3_premium_orig + @v_layer3_premium_orig
			SET @v_aorta_layer4_premium_orig = @v_aorta_layer4_premium_orig + @v_layer4_premium_orig
		END

		IF @v_aorta_alloc_switch = 'Y'
		BEGIN
			GOTO ALLOCATEAORTALOOP
		END

		IF @v_aorta_alloc_switch in ('E','O','U')
		BEGIN
			SET @AcctPremUSD = @v_aorta_AcctPremUSD 
			SET @AcctPremOrig = @v_aorta_AcctPremOrig
			SET @v_layer1_premium_usd = @v_aorta_layer1_premium_usd
			SET @v_layer2_premium_usd = @v_aorta_layer2_premium_usd
			SET @v_layer3_premium_usd = @v_aorta_layer3_premium_usd
			SET @v_layer4_premium_usd = @v_aorta_layer4_premium_usd
			SET @v_layer1_premium_orig = @v_aorta_layer1_premium_orig
			SET @v_layer2_premium_orig = @v_aorta_layer2_premium_orig
			SET @v_layer3_premium_orig = @v_aorta_layer3_premium_orig
			SET @v_layer4_premium_orig = @v_aorta_layer4_premium_orig
		END

		set @v_rows_processed = @v_rows_processed + 1

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM_BINDER
			(BINDER_MSTR_PLCY_NBR,CHILD_MSTR_PLCY_NBR,treaty_id,alloctype,TXN_PROD_DEPT_CD,TRANSACTION_LINE_OF_BUSIN,automated_yn,
			 fac_indicator_yn,fac_prm_usd,transaction_prm_usd,layer1_prm_usd,layer2_prm_usd,layer3_prm_usd,layer4_prm_usd,
			 OriginalCurrencyCode,fac_prm_orig,transaction_prm_orig,layer1_prm_orig,layer2_prm_orig,layer3_prm_orig,layer4_prm_orig,insert_datetime)
			VALUES (@v_BINDER_MSTR_PLCY_NBR,@v_CHILD_MSTR_PLCY_NBR,@TREATY_ID,@v_aorta_alloc_switch,@v_prod_dept_code,@v_lob_code,
					'Y','N',0,@AcctPremUSD,@v_layer1_premium_usd,@v_layer2_premium_usd,@v_layer3_premium_usd,@v_layer4_premium_usd,
					@OriginalCurrencyCode,0,@AcctPremOrig,@v_layer1_premium_orig,@v_layer2_premium_orig,@v_layer3_premium_orig,
					@v_layer4_premium_orig,getdate()) 
		
		GOTO ALLOCATELOOP

    ALLOCATEWRITELOG:

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATION_LOG
			(time_stamp,procedure_name,transaction_id,error_message)
			VALUES (getdate(),@v_process_name,@v_trx_being_processed,@v_log_message) 
		
		GOTO ALLOCATELOOP

    ALLOCATEFINISH:

		CLOSE reins_trx_cursor
		DEALLOCATE reins_trx_cursor
           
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
						
        COMMIT TRANSACTION 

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

