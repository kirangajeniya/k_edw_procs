-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_allocate_programs_property_xol


CREATE PROCEDURE dbo.usp_allocate_programs_property_xol
	@Period VARCHAR(10)
AS 

/*
 *	Name:			dbo.usp_allocate_programs_property_xol
 *	Author:			Tom Pickrell
 *	Date:			2015-01-14
 *	Description:	
 *	Revision:		2016-03-28 - Update code to look for coverage code of fire, allied or inland instead of aslob 10, 20 or 90
 *                               when locating a transaction to attach to, as starting 1/1/16 aslob is now 51
 *	        		2016-10-26 - Update code for Winery calculation
 *	        		2017-02-26 - Add POL.POLICY_SOURCE = 'DRAGON' to program data queries for performance
 *	        		2017-12-01 - Update for aorta update to us property risk table
 *
 */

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
        @vdtPeriodDate AS DATETIME ,
        @vdtLastDateofMonth AS DATETIME ,
        @vdtDateLastMonth AS DATETIME ,
        @vdtProcessDate AS DATETIME ,
        @vdtMaxWineryPkgExpDate AS DATETIME ,
        @vdtMaxWineREPkgExpDate AS DATETIME ,
        @vdtWineEndDate AS DATETIME ,
        @v_accounting_period VARCHAR(8) ,
        @v_accounting_period_lm VARCHAR(8) ,
        @v_accounting_period_wine VARCHAR(8) ,
        @v_log_message VARCHAR(4000) ,
        @v_trx_being_processed varchar(255) ,
        @v_wrote_log_data char(1) ,
        @v_update_allocations char(1) ,
        @v_first_record char(1) ,
        @V_LAST_TREATY_ID INT ,
        @V_LAST_PLCY_NBR varchar(75) ,
        @V_LAST_ADDRESS NVARCHAR(1024) ,
        @V_LAST_CITY NVARCHAR(1024) ,
        @V_LAST_SUBDIVISION NVARCHAR(1024) ,
        @v_limit decimal(20,8) ,
        @v_limit_adj decimal(20,8) ,
        @v_limit_ceded decimal(20,8) ,
        @v_ceded_premium money ,
        @v_layer1_premium money ,
        @v_layer2_premium money ,
        @v_addr_layer1_premium money ,
        @v_addr_layer2_premium money ,
        @v_alloc_layer1_premium money ,
        @v_alloc_layer2_premium money ,
        @v_alloc_tiv AS decimal(20,8) ,
        @v_state_group int ,
        @v_alloc_pct as float ,
        @v_alloc_pct2 as float ,
        @v_ceded_premium_cm money ,
        @v_layer1_premium_cm money ,
        @v_layer2_premium_cm money ,
        @v_ceded_premium_lm money ,
        @v_layer1_premium_lm money ,
        @v_layer2_premium_lm money ,
        @v_ceded_premium_10 money ,
        @v_layer1_premium_10 money ,
        @v_layer2_premium_10 money ,
        @v_ceded_premium_20 money ,
        @v_layer1_premium_20 money ,
        @v_layer2_premium_20 money ,
        @v_ceded_premium_90 money ,
        @v_layer1_premium_90 money ,
        @v_layer2_premium_90 money ,
        @AUDIT_NBR_10 AS VARCHAR(255) ,
        @STATSHEADERSEQ_10 AS VARCHAR(255) ,
        @StatsSecSeq_10 AS VARCHAR(255) ,
        @StatsAmtSeq_10 AS VARCHAR(255) ,
        @StatsPostingSeq_10 AS VARCHAR(255) ,
        @StatsLedgerSeq_10 AS VARCHAR(255) ,
        @DARWIN_TRX_ID_10 as int ,
        @COVERAGE_10 as varchar(10) ,
        @FacPremUSD as money ,
        @FacPremOrig as money ,
        @AcctPremUSD_10 as money ,
        @AcctPremOrig_10 as money ,
        @OriginalCurrencyCode_10 AS VARCHAR(255) ,
        @AUDIT_NBR_20 AS VARCHAR(255) ,
        @STATSHEADERSEQ_20 AS VARCHAR(255) ,
        @StatsSecSeq_20 AS VARCHAR(255) ,
        @StatsAmtSeq_20 AS VARCHAR(255) ,
        @StatsPostingSeq_20 AS VARCHAR(255) ,
        @StatsLedgerSeq_20 AS VARCHAR(255) ,
        @DARWIN_TRX_ID_20 as int ,
        @COVERAGE_20 as varchar(10) ,
        @AcctPremUSD_20 as money ,
        @AcctPremOrig_20 as money ,
        @OriginalCurrencyCode_20 AS VARCHAR(255) ,
        @AUDIT_NBR_90 AS VARCHAR(255) ,
        @STATSHEADERSEQ_90 AS VARCHAR(255) ,
        @StatsSecSeq_90 AS VARCHAR(255) ,
        @StatsAmtSeq_90 AS VARCHAR(255) ,
        @StatsPostingSeq_90 AS VARCHAR(255) ,
        @StatsLedgerSeq_90 AS VARCHAR(255) ,
        @DARWIN_TRX_ID_90 as int ,
        @COVERAGE_90 as varchar(10) ,
        @AcctPremUSD_90 as money ,
        @AcctPremOrig_90 as money ,
        @OriginalCurrencyCode_90 AS VARCHAR(255) ,
        @AcctPremUSD as money ,
        @AcctPremOrig as money ,
        @v_layer1_premium_usd money ,
        @v_layer2_premium_usd money ,
        @v_layer3_premium_usd money ,
        @v_layer4_premium_usd money ,
        @v_layer1_premium_orig money ,
        @v_layer2_premium_orig money ,
        @v_layer3_premium_orig money ,
        @v_layer4_premium_orig money

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
				
		IF isdate(@Period) = 0 
		BEGIN
			SET @v_user_message = 'Proc abort - Period date supplied is not a valid date: ' + @Period
			GOTO ENDPROC----do not run the proc
		END
		
		SET @vdtPeriodDate = @Period
		SET @vdtLastDateofMonth = DateAdd(Month, 1, @vdtPeriodDate - Day(@vdtPeriodDate) + 1) -1

		IF @vdtPeriodDate <> @vdtLastDateofMonth
		BEGIN
			SET @v_user_message = 'Proc abort - Period date supplied must be the last date of the month: ' + @Period
			GOTO ENDPROC----do not run the proc
		END
		
		set @v_accounting_period = convert(varchar(4),year(@vdtPeriodDate)) + '/' + case when month(@vdtPeriodDate) < 10 then '0' else '' end + convert(varchar(2),month(@vdtPeriodDate))

		SET @vdtDateLastMonth = DATEADD(mm, DATEDIFF(mm,0,@vdtPeriodDate), 0)-1
		
		set @v_accounting_period_lm = convert(varchar(4),year(@vdtDateLastMonth)) + '/' + case when month(@vdtDateLastMonth) < 10 then '0' else '' end + convert(varchar(2),month(@vdtDateLastMonth))

		set @v_wrote_log_data = 'N'
		set @v_first_record = 'Y'
		
		DECLARE @TREATY_ID AS INT ,
		    @TREATY_NAME AS VARCHAR(50) ,
		    @LAYER1_CEILING AS NUMERIC(18,0) ,
		    @LAYER2_CEILING AS NUMERIC(18,0) ,
		    @LAYER3_CEILING AS NUMERIC(18,0) ,
		    @LAYER4_CEILING AS NUMERIC(18,0) ,
		    @prod_cd AS VARCHAR(30) ,
		    @plcy_nbr AS VARCHAR(75) ,
		    @assrd_name AS VARCHAR(50) ,
		    @InceptionDate AS datetime ,
		    @ExpiryDate AS datetime ,
		    @TransactionId AS decimal(32,8) ,
		    @RiskId AS NVARCHAR(1024) ,
		    @RiskNumber AS NVARCHAR(1024) ,
		    @AddressLine1 AS NVARCHAR(1024) ,
		    @City AS NVARCHAR(1024) ,
		    @Subdivision AS NVARCHAR(1024) ,
		    @PostalCode AS NVARCHAR(1024) ,
		    @County AS NVARCHAR(1024) ,
		    @Address AS NVARCHAR(1024) ,
		    @CoastalDistance AS decimal(20,8) ,
		    @ExclusionWindHail AS bit ,
		    @LimitBuilding AS decimal(20,8) ,
		    @LimitContentsPP AS decimal(20,8) ,
		    @LimitPP AS decimal(20,8) ,
		    @RISKLimitBuilding AS decimal(20,8) ,
		    @RISKLimitContents AS decimal(20,8) ,
		    @RISKLimitNSPP AS decimal(20,8) ,
		    @RISKLimitStockPP AS decimal(20,8) ,
		    @RISKLimitBIEE AS decimal(20,8) ,
		    @RISKExtraField01 AS decimal(20,8) ,
		    @RISKExtraField05 AS decimal(20,8) ,
		    @RISKExtraField10 AS decimal(20,8) ,
		    @RISKTIV AS decimal(20,8) ,
		    @ADDRLimitBuilding AS decimal(20,8) ,
		    @ADDRLimitContents AS decimal(20,8) ,
		    @ADDRLimitBIEE AS decimal(20,8) ,
		    @ADDRTIV AS decimal(20,8)
            
		/******************************************************************************************************************
		Declare cursor to get the risks to allocate for the APR Package product
		*******************************************************************************************************************/

		DECLARE reins_trx_aprpkg_cursor CURSOR
		FOR
			select risk.TREATY_ID,risk.TREATY_NAME,risk.LAYER1_CEILING,
			       (select TL.LAYER_CEILING from EDW_PREPROD.dbo.LOOKUP_TREATY_LAYERS TL where risk.TREATY_ID = TL.TREATY_ID and TL.LAYER_NUM = 2) as LAYER2_CEILING,
			       (select TL.LAYER_CEILING from EDW_PREPROD.dbo.LOOKUP_TREATY_LAYERS TL where risk.TREATY_ID = TL.TREATY_ID and TL.LAYER_NUM = 3) as LAYER3_CEILING,
			       (select TL.LAYER_CEILING from EDW_PREPROD.dbo.LOOKUP_TREATY_LAYERS TL where risk.TREATY_ID = TL.TREATY_ID and TL.LAYER_NUM = 4) as LAYER4_CEILING,
				   risk.prod_cd,risk.plcy_nbr,risk.assrd_name,risk.InceptionDate,risk.ExpiryDate,risk.TransactionId,risk.RiskId,risk.RiskNumber,
				   risk.AddressLine1,risk.City,risk.Subdivision,risk.PostalCode,risk.County,risk.CoastalDistance,risk.ExclusionWindHail,
				   risk.LimitBuilding,risk.LimitContentsPP,risk.LimitPP,risk.RISKLimitBuilding,risk.RISKLimitContents,risk.RISKLimitBIEE,
				   risk.RISKLimitBuilding+risk.RISKLimitContents+risk.RISKLimitBIEE as RISKTIV from (
			SELECT TREATY.TREATY_ID,TREATY.TREATY_NAME,TL.LAYER_CEILING as LAYER1_CEILING,pol.prod_cd,pol.plcy_nbr,pol.assrd_name,pol.INCEPT__1 as InceptionDate,pol.EXP__1 as ExpiryDate,
				   rd.TransactionId,rd.RiskId,rd.RiskNumber,rd.AddressLine1,rd.City,rd.Subdivision,rd.PostalCode,rd.County,rd.CoastalDistance,rd.ExclusionWindHail,
				   rd.LimitBuilding,rd.LimitContentsPP,rd.LimitPP,
				  (select sum(LimitBuilding)
					FROM EDW_PREPROD.aorta.UsRiskProperty x
					  where x.TransactionId = rd.TransactionId
					  and x.FeedInternalId = rd.FeedInternalId
					  and x.policynumber = rd.PolicyNumber
					  and x.AddressLine1 = rd.AddressLine1
					  and x.City = rd.City
					  and x.Subdivision = rd.Subdivision) as RISKLimitBuilding,
				  (select sum(LimitContentsPP)
					FROM EDW_PREPROD.aorta.UsRiskProperty x
					  where x.TransactionId = rd.TransactionId
					  and x.FeedInternalId = rd.FeedInternalId
					  and x.policynumber = rd.PolicyNumber
					  and x.AddressLine1 = rd.AddressLine1
					  and x.City = rd.City
					  and x.Subdivision = rd.Subdivision) as RISKLimitContents,
				  case when POL.prod_cd = 'APRPKG' then 500000 else
				  (select max(LimitBIEE)
					FROM EDW_PREPROD.aorta.UsRiskProperty x
					  where x.TransactionId = rd.TransactionId
					  and x.FeedInternalId = rd.FeedInternalId
					  and x.policynumber = rd.PolicyNumber) end as RISKLimitBIEE
			  FROM EDW_PREPROD.aorta.UsRiskProperty rd
				INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW att_plcy	
					on att_plcy.plcy_nbr like rd.policynumber + '/%' and 
					convert(DATE,att_plcy.INCEPT__1) = convert(DATE,rd.PolicyEffectiveDate) and
					att_plcy.END_DATE = '12/31/9999'
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL on POL.BE_ID = ATT_PLCY.MSTR_PLCY_CD and pol.PLCY_STAT_NAME = 'Policy Bound' and POL.prod_cd in ('APRPKG','APRPLUSPKG')
				INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_ATTACH_PRODCODE TAP on POL.prod_cd = TAP.ProdCode
				INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_TO_ALLOCATE TREATY on TAP.TREATY_ID = TREATY.TREATY_ID and TREATY.TREATY_TYPE = 'Programs Prop XOL'
				INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_LAYERS TL on TREATY.TREATY_ID = TL.TREATY_ID and TL.LAYER_NUM = 1
			  where 
				rd.FeedInternalId = (select max(x.FeedInternalId) from EDW_PREPROD.aorta.UsRiskProperty x where x.PolicyNumber = rd.PolicyNumber) and 
				rd.TransactionId = 
					(select max(z.TransactionId) 
					from EDW_PREPROD.aorta.UsRiskProperty z
					where z.PolicyNumber = rd.PolicyNumber
					and z.FeedInternalId = rd.FeedInternalId
					and z.RiskId = rd.RiskId) and
				POL.POLICY_SOURCE = 'DRAGON' and
				POL.INCEPT__1 between TAP.TREATYEFFDATE and TAP.TREATYEXPDATE and
				POL.INCEPT__1 <= @vdtPeriodDate
			) risk
			order by risk.TREATY_ID ASC,risk.plcy_nbr ASC,risk.AddressLine1,risk.City,risk.Subdivision,risk.CoastalDistance DESC
			  
		OPEN reins_trx_aprpkg_cursor

    ALLOCATEAPRPKGLOOP:

		FETCH NEXT FROM reins_trx_aprpkg_cursor INTO @TREATY_ID, @TREATY_NAME, @LAYER1_CEILING, @LAYER2_CEILING, @LAYER3_CEILING, @LAYER4_CEILING, 
                                                     @prod_cd, @plcy_nbr, @assrd_name, @InceptionDate, @ExpiryDate, @TransactionId, @RiskId, @RiskNumber, 
                                                     @AddressLine1, @City, @Subdivision, @PostalCode, @County,  @CoastalDistance, @ExclusionWindHail,
                                                     @LimitBuilding,  @LimitContentsPP, @LimitPP, @RISKLimitBuilding, @RISKLimitContents, @RISKLimitBIEE, @RISKTIV
                                         
		IF @@FETCH_STATUS <> 0 GOTO ALLOCATEAPRPKGFINISH
        
		IF @RISKTIV <= @LAYER1_CEILING GOTO ALLOCATEAPRPKGLOOP

      	/******************************************************************************************************************
		Make sure there is a transaction for this policy to attach allocation to, if not skip for this month
		*******************************************************************************************************************/

		SET @DARWIN_TRX_ID_10 = 0
		SET @COVERAGE_10 = '*'
		SET @AcctPremUSD_10 = 0

        select  top 1

			@DARWIN_TRX_ID_10 = rs.darwin_trx_id,
			@COVERAGE_10 = rs.coverage,
			@AcctPremUSD_10 = rs.premiumusd

        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_AP ON RS.ACCOUNTING_PERIOD_MONTH__ = MT_AP.BE_ID
        WHERE   mpd.PLCY_NBR = @plcy_nbr and rs.premiumusd <> 0 and rs.coverage in ('ALLIED','FIRE','INLAND') and MT_AP.MONTH_CODE <= replace(@v_accounting_period,'/','M')
		order by rs.darwin_trx_id asc,rs.premiumusd desc

		if @AcctPremUSD_10 = 0 GOTO ALLOCATEAPRPKGLOOP

		IF @v_first_record = 'Y'
			BEGIN
				set @v_first_record = 'N'
				GOTO ALLOCATEAPRPKGNEWITEM
			END
				
		IF @TREATY_ID = @V_LAST_TREATY_ID and 
		   @plcy_nbr = @V_LAST_PLCY_NBR and
		   @AddressLine1 = @V_LAST_ADDRESS and
		   @City = @V_LAST_CITY and
		   @Subdivision = @V_LAST_SUBDIVISION
			BEGIN
				GOTO ALLOCATEAPRPKGLOOP
			END
		   
    ALLOCATEAPRPKGNEWITEM:

		SET @V_LAST_TREATY_ID = @TREATY_ID
		SET @V_LAST_PLCY_NBR = @plcy_nbr
		SET @V_LAST_ADDRESS = @AddressLine1
		SET @V_LAST_CITY = @City
		SET @V_LAST_SUBDIVISION = @Subdivision

		if @ExclusionWindHail = 1 GOTO ALLOCATEAPRPKGLOOP

		if @Subdivision = 'NY' and (@CoastalDistance > 0 and @CoastalDistance < 1)
			BEGIN
				GOTO ALLOCATEAPRPKGLOOP
			END

		if @Subdivision in ('AL','GA','NC','SC') and (@CoastalDistance > 0 and @CoastalDistance < 5)
			BEGIN
				GOTO ALLOCATEAPRPKGLOOP
			END

		set @v_state_group = 0

		if @Subdivision in ('AL','GA','LA','MS','NC','SC','TX','VA') and (@CoastalDistance > 0 and @CoastalDistance < 25)
			BEGIN
				set @v_state_group = 1
			END

		if @Subdivision in ('CT','DE','ME','MD','MA','NH','NJ','NY','RI') and (@CoastalDistance > 0 and @CoastalDistance < 5)
			BEGIN
				set @v_state_group = 2
			END

		if @RISKTIV > @LAYER3_CEILING
			BEGIN
				SET @v_limit = @LAYER3_CEILING - @LAYER1_CEILING
			END
		else
			BEGIN
				SET @v_limit = @RISKTIV - @LAYER1_CEILING
			END

		set @v_alloc_pct = 0

		SELECT @v_alloc_pct = Premallocpct
		FROM EDW_PREPROD.dbo.LOOKUP_APRPKG_ALLOC_PCT
		where TREATY_ID = @V_LAST_TREATY_ID
		and StateGroup = @v_state_group
		and @v_limit between Limit1 and Limit2

		if @v_alloc_pct = 0 GOTO ALLOCATEAPRPKGLOOP

		set @v_limit_adj = @v_limit / 100
		set @v_limit_ceded = @v_limit_adj * @v_alloc_pct
		set @v_ceded_premium = round(@v_limit_ceded,2)

		if @v_ceded_premium < 500
			BEGIN
				SET @v_ceded_premium = 500
				SET @v_layer1_premium = 500
				SET @v_layer2_premium = 0
				GOTO ALLOCATEAPRPKGDONE
			END

		if @v_limit <= @LAYER2_CEILING - @LAYER1_CEILING
			BEGIN
				set @v_layer1_premium = @v_ceded_premium
				SET @v_layer2_premium = 0
			END
		else
			BEGIN
				set @v_limit_adj = (@LAYER2_CEILING - @LAYER1_CEILING) / 100
				set @v_limit_ceded = @v_limit_adj * @v_alloc_pct
				set @v_layer1_premium = round(@v_limit_ceded,2)
				set @v_layer2_premium = @v_ceded_premium - @v_layer1_premium
			END

    ALLOCATEAPRPKGDONE:

		set @v_rows_processed = @v_rows_processed + 1

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_PROGRAM_XOL_ALLOCATION
			(AccountingPeriod,treaty_id,prod_cd,plcy_nbr,assrd_name,InceptionDate,ExpiryDate,Address,City,State,PostalCode,County,CoastalDistance,
			 LimitBuilding,LimitContents,LimitBIEE,TotalTIV,ceded_premium,layer1_prm_usd,layer2_prm_usd,rate_layer1,rate_layer2)
			VALUES (@v_accounting_period,@TREATY_ID,@prod_cd,@plcy_nbr,@assrd_name,@InceptionDate,@ExpiryDate,@AddressLine1,@City,@Subdivision,@PostalCode,@County,@CoastalDistance,
					@RISKLimitBuilding,@RISKLimitContents,@RISKLimitBIEE,@RISKTIV,@v_ceded_premium,@v_layer1_premium,@v_layer2_premium,@v_alloc_pct,@v_alloc_pct)
		
		GOTO ALLOCATEAPRPKGLOOP

    ALLOCATEAPRPKGFINISH:

		CLOSE reins_trx_aprpkg_cursor
		DEALLOCATE reins_trx_aprpkg_cursor
           
		set @v_first_record = 'Y'

		/******************************************************************************************************************
		Declare cursor to get the risks to allocate for the WaterPlus Package product
		*******************************************************************************************************************/

		DECLARE reins_trx_wtrpkg_cursor CURSOR
		FOR
			select risk.TREATY_ID,risk.TREATY_NAME,risk.LAYER1_CEILING,
			       (select TL.LAYER_CEILING from EDW_PREPROD.dbo.LOOKUP_TREATY_LAYERS TL where risk.TREATY_ID = TL.TREATY_ID and TL.LAYER_NUM = 2) as LAYER2_CEILING,
			       (select TL.LAYER_CEILING from EDW_PREPROD.dbo.LOOKUP_TREATY_LAYERS TL where risk.TREATY_ID = TL.TREATY_ID and TL.LAYER_NUM = 3) as LAYER3_CEILING,
			       (select TL.LAYER_CEILING from EDW_PREPROD.dbo.LOOKUP_TREATY_LAYERS TL where risk.TREATY_ID = TL.TREATY_ID and TL.LAYER_NUM = 4) as LAYER4_CEILING,
				   risk.prod_cd,risk.plcy_nbr,risk.assrd_name,risk.InceptionDate,risk.ExpiryDate,risk.TransactionId,risk.RiskId,risk.RiskNumber,
				   risk.AddressLine1,risk.City,risk.Subdivision,risk.PostalCode,risk.County,risk.CoastalDistance,risk.ExclusionWindHail,
				   risk.LimitBuilding,risk.LimitContentsPP,risk.LimitPP,risk.RISKLimitBuilding,risk.RISKLimitContents,risk.RISKLimitBIEE,
				   risk.RISKLimitBuilding+risk.RISKLimitContents+risk.RISKLimitBIEE as RISKTIV from (
			SELECT TREATY.TREATY_ID,TREATY.TREATY_NAME,TL.LAYER_CEILING as LAYER1_CEILING,pol.prod_cd,pol.plcy_nbr,pol.assrd_name,pol.INCEPT__1 as InceptionDate,pol.EXP__1 as ExpiryDate,
				   rd.TransactionId,rd.RiskId,rd.RiskNumber,rd.AddressLine1,rd.City,rd.Subdivision,rd.PostalCode,rd.County,rd.CoastalDistance,rd.ExclusionWindHail,
				   rd.LimitBuilding,rd.LimitContentsPP,rd.LimitPP,
				  (select sum(LimitBuilding)
					FROM EDW_PREPROD.aorta.UsRiskProperty x
					  where x.TransactionId = rd.TransactionId
					  and x.FeedInternalId = rd.FeedInternalId
					  and x.policynumber = rd.PolicyNumber
					  and x.AddressLine1 = rd.AddressLine1
					  and x.City = rd.City
					  and x.Subdivision = rd.Subdivision) as RISKLimitBuilding,
				  (select sum(LimitContentsPP)
					FROM EDW_PREPROD.aorta.UsRiskProperty x
					  where x.TransactionId = rd.TransactionId
					  and x.FeedInternalId = rd.FeedInternalId
					  and x.policynumber = rd.PolicyNumber
					  and x.AddressLine1 = rd.AddressLine1
					  and x.City = rd.City
					  and x.Subdivision = rd.Subdivision) as RISKLimitContents,
				  (select max(LimitBIEE)
					FROM EDW_PREPROD.aorta.UsRiskProperty x
					  where x.TransactionId = rd.TransactionId
					  and x.FeedInternalId = rd.FeedInternalId
					  and x.policynumber = rd.PolicyNumber) as RISKLimitBIEE
			  FROM EDW_PREPROD.aorta.UsRiskProperty rd
				INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW att_plcy	
					on att_plcy.plcy_nbr like rd.policynumber + '/%' and 
					convert(DATE,att_plcy.INCEPT__1) = convert(DATE,rd.PolicyEffectiveDate) and
					att_plcy.END_DATE = '12/31/9999'
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL on POL.BE_ID = ATT_PLCY.MSTR_PLCY_CD and pol.PLCY_STAT_NAME = 'Policy Bound' and POL.prod_cd = 'WTRPKG'
				INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_ATTACH_PRODCODE TAP on POL.prod_cd = TAP.ProdCode
				INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_TO_ALLOCATE TREATY on TAP.TREATY_ID = TREATY.TREATY_ID and TREATY.TREATY_TYPE = 'Programs Prop XOL'
				INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_LAYERS TL on TREATY.TREATY_ID = TL.TREATY_ID and TL.LAYER_NUM = 1
			  where 
				rd.FeedInternalId = (select max(x.FeedInternalId) from EDW_PREPROD.aorta.UsRiskProperty x where x.PolicyNumber = rd.PolicyNumber) and 
				rd.TransactionId = 
					(select max(z.TransactionId) 
					from EDW_PREPROD.aorta.UsRiskProperty z
					where z.PolicyNumber = rd.PolicyNumber
					and z.FeedInternalId = rd.FeedInternalId
					and z.RiskId = rd.RiskId) and
				POL.POLICY_SOURCE = 'DRAGON' and
				POL.INCEPT__1 between TAP.TREATYEFFDATE and TAP.TREATYEXPDATE and
				POL.INCEPT__1 <= @vdtPeriodDate
			) risk
			order by risk.TREATY_ID ASC,risk.plcy_nbr ASC,risk.AddressLine1,risk.City,risk.Subdivision,risk.CoastalDistance DESC
						  
		OPEN reins_trx_wtrpkg_cursor

    ALLOCATEWTRPKGLOOP:

		FETCH NEXT FROM reins_trx_wtrpkg_cursor INTO @TREATY_ID, @TREATY_NAME, @LAYER1_CEILING, @LAYER2_CEILING, @LAYER3_CEILING, @LAYER4_CEILING, 
                                                     @prod_cd, @plcy_nbr, @assrd_name, @InceptionDate, @ExpiryDate, @TransactionId, @RiskId, @RiskNumber, 
                                                     @AddressLine1, @City, @Subdivision, @PostalCode, @County,  @CoastalDistance, @ExclusionWindHail,
                                                     @LimitBuilding,  @LimitContentsPP, @LimitPP, @RISKLimitBuilding, @RISKLimitContents, @RISKLimitBIEE, @RISKTIV
                                         
		IF @@FETCH_STATUS <> 0 GOTO ALLOCATEWTRPKGFINISH 
        
		IF @RISKTIV <= @LAYER1_CEILING GOTO ALLOCATEWTRPKGLOOP

      	/******************************************************************************************************************
		Make sure there is a transaction for this policy to attach allocation to, if not skip for this month
		*******************************************************************************************************************/

		SET @DARWIN_TRX_ID_10 = 0
		SET @COVERAGE_10 = '*'
		SET @AcctPremUSD_10 = 0

        select  top 1

			@DARWIN_TRX_ID_10 = rs.darwin_trx_id,
			@COVERAGE_10 = rs.coverage,
			@AcctPremUSD_10 = rs.premiumusd

        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_AP ON RS.ACCOUNTING_PERIOD_MONTH__ = MT_AP.BE_ID
        WHERE   mpd.PLCY_NBR = @plcy_nbr and rs.premiumusd <> 0 and rs.coverage in ('ALLIED','FIRE','INLAND') and MT_AP.MONTH_CODE <= replace(@v_accounting_period,'/','M')
		order by rs.darwin_trx_id asc,rs.premiumusd desc

		if @AcctPremUSD_10 = 0 GOTO ALLOCATEWTRPKGLOOP

		IF @v_first_record = 'Y'
			BEGIN
				set @v_first_record = 'N'
				GOTO ALLOCATEWTRPKGNEWITEM
			END
				
		IF @TREATY_ID = @V_LAST_TREATY_ID and 
		   @plcy_nbr = @V_LAST_PLCY_NBR and
		   @AddressLine1 = @V_LAST_ADDRESS and
		   @City = @V_LAST_CITY and
		   @Subdivision = @V_LAST_SUBDIVISION
			BEGIN
				GOTO ALLOCATEWTRPKGLOOP
			END
		   
    ALLOCATEWTRPKGNEWITEM:

		SET @V_LAST_TREATY_ID = @TREATY_ID
		SET @V_LAST_PLCY_NBR = @plcy_nbr
		SET @V_LAST_ADDRESS = @AddressLine1
		SET @V_LAST_CITY = @City
		SET @V_LAST_SUBDIVISION = @Subdivision

		if @ExclusionWindHail = 1 GOTO ALLOCATEWTRPKGLOOP

		if @Subdivision in ('CT','DE','ME','MD','MA','NH','NJ','NY','RI') and (@CoastalDistance > 0 and @CoastalDistance < 1)
			BEGIN
				GOTO ALLOCATEWTRPKGLOOP
			END

		if @Subdivision in ('AL','GA','LA','MS','NC','SC','TX','VA') and (@CoastalDistance > 0 and @CoastalDistance < 5)
			BEGIN
				GOTO ALLOCATEWTRPKGLOOP
			END

		set @v_state_group = 0

		if @Subdivision in ('AL','GA','LA','MS','NC','SC','TX','VA') and (@CoastalDistance > 0 and @CoastalDistance < 25)
			BEGIN
				set @v_state_group = 1
			END

		if @Subdivision in ('CT','DE','ME','MD','MA','NH','NJ','NY','RI') and (@CoastalDistance > 0 and @CoastalDistance < 5)
			BEGIN
				set @v_state_group = 2
			END

		if @RISKTIV > @LAYER3_CEILING
			BEGIN
				SET @v_limit = @LAYER3_CEILING - @LAYER1_CEILING
			END
		else
			BEGIN
				SET @v_limit = @RISKTIV - @LAYER1_CEILING
			END

		set @v_alloc_pct = 0

		SELECT @v_alloc_pct = Premallocpct
		FROM EDW_PREPROD.dbo.LOOKUP_WTRPKG_ALLOC_PCT
		where TREATY_ID = @V_LAST_TREATY_ID
		and StateGroup = @v_state_group
		and @v_limit between Limit1 and Limit2

		if @v_alloc_pct = 0 GOTO ALLOCATEWTRPKGLOOP

		set @v_limit_adj = @v_limit / 100
		set @v_limit_ceded = @v_limit_adj * @v_alloc_pct
		set @v_ceded_premium = round(@v_limit_ceded,2)

		if @v_ceded_premium < 500
			BEGIN
				SET @v_ceded_premium = 500
				SET @v_layer1_premium = 500
				SET @v_layer2_premium = 0
				GOTO ALLOCATEWTRPKGDONE
			END

		if @v_limit <= @LAYER2_CEILING - @LAYER1_CEILING
			BEGIN
				set @v_layer1_premium = @v_ceded_premium
				SET @v_layer2_premium = 0
			END
		else
			BEGIN
				set @v_limit_adj = (@LAYER2_CEILING - @LAYER1_CEILING) / 100
				set @v_limit_ceded = @v_limit_adj * @v_alloc_pct
				set @v_layer1_premium = round(@v_limit_ceded,2)
				set @v_layer2_premium = @v_ceded_premium - @v_layer1_premium
			END

    ALLOCATEWTRPKGDONE:

		set @v_rows_processed = @v_rows_processed + 1

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_PROGRAM_XOL_ALLOCATION
			(AccountingPeriod,treaty_id,prod_cd,plcy_nbr,assrd_name,InceptionDate,ExpiryDate,Address,City,State,PostalCode,County,CoastalDistance,
			 LimitBuilding,LimitContents,LimitBIEE,TotalTIV,ceded_premium,layer1_prm_usd,layer2_prm_usd,rate_layer1,rate_layer2)
			VALUES (@v_accounting_period,@TREATY_ID,@prod_cd,@plcy_nbr,@assrd_name,@InceptionDate,@ExpiryDate,@AddressLine1,@City,@Subdivision,@PostalCode,@County,@CoastalDistance,
					@RISKLimitBuilding,@RISKLimitContents,@RISKLimitBIEE,@RISKTIV,@v_ceded_premium,@v_layer1_premium,@v_layer2_premium,@v_alloc_pct,@v_alloc_pct)
		
		GOTO ALLOCATEWTRPKGLOOP

    ALLOCATEWTRPKGFINISH:

		CLOSE reins_trx_wtrpkg_cursor
		DEALLOCATE reins_trx_wtrpkg_cursor
           
		/******************************************************************************************************************
		Get the addresses to allocate for the WineryPlus Package product
		*******************************************************************************************************************/

		SELECT TREATY.TREATY_ID,TREATY.TREATY_NAME,TL.LAYER_CEILING as LAYER1_CEILING,pol.prod_cd,pol.plcy_nbr,pol.assrd_name,pol.INCEPT__1 as InceptionDate,
				case when pol.PLCY_STAT_NAME = 'Cancelled' then att_plcy.SUBCANCELLATIONDATE else pol.EXP__1 end as ExpiryDate,
				rd.TransactionId,rd.RiskId,rd.RiskNumber,rd.AddressLine1,rd.City,rd.Subdivision,rd.PostalCode,rd.County,
				case when charindex(' Suite',rd.AddressLine1) > 2 then left(rd.AddressLine1,charindex(' Suite',rd.AddressLine1)-2) 
				     when charindex(' Unit',rd.AddressLine1) > 2 then left(rd.AddressLine1,charindex(' Unit',rd.AddressLine1)-2) 
				     when charindex(', #',rd.AddressLine1) > 1 then left(rd.AddressLine1,charindex(', #',rd.AddressLine1)-1) 
				     when charindex(' #',rd.AddressLine1) > 1 then left(rd.AddressLine1,charindex(' #',rd.AddressLine1)-1) 
				     else rd.AddressLine1 end as Address,
				rd.LimitBuilding,rd.LimitPP,rd.ExtraField01,rd.ExtraField05,rd.LimitContentsPP,rd.LimitOthersPP,rd.LimitStockPP,
				(select sum(LimitBuilding)
				FROM EDW_PREPROD.aorta.UsRiskProperty x
					where x.TransactionId = rd.TransactionId
					and x.FeedInternalId = rd.FeedInternalId
					and x.policynumber = rd.PolicyNumber
					and x.AddressLine1 = rd.AddressLine1) as RISKLimitBuilding,
				(select sum(LimitPP)
				FROM EDW_PREPROD.aorta.UsRiskProperty x
					where x.TransactionId = rd.TransactionId
					and x.FeedInternalId = rd.FeedInternalId
					and x.policynumber = rd.PolicyNumber
					and x.AddressLine1 = rd.AddressLine1) as RISKLimitContents,
				(select sum(case when ISNUMERIC(ExtraField01) = 1 then convert(decimal(20,8),ExtraField01) else 0 end)
				FROM EDW_PREPROD.aorta.UsRiskProperty x
					where x.TransactionId = rd.TransactionId
					and x.FeedInternalId = rd.FeedInternalId
					and x.policynumber = rd.PolicyNumber
					and x.AddressLine1 = rd.AddressLine1) as RISKExtraField01,
				(select sum(case when ISNUMERIC(ExtraField05) = 1 then convert(decimal(20,8),ExtraField05) else 0 end)
				FROM EDW_PREPROD.aorta.UsRiskProperty x
					where x.TransactionId = rd.TransactionId
					and x.FeedInternalId = rd.FeedInternalId
					and x.policynumber = rd.PolicyNumber
					and x.AddressLine1 = rd.AddressLine1) as RISKExtraField05,
				(select sum(LimitContentsPP+LimitOthersPP)
				FROM EDW_PREPROD.aorta.UsRiskProperty x
					where x.TransactionId = rd.TransactionId
					and x.FeedInternalId = rd.FeedInternalId
					and x.policynumber = rd.PolicyNumber
					and x.AddressLine1 = rd.AddressLine1) as RISKLimitNSPP,
				(select sum(LimitStockPP)
				FROM EDW_PREPROD.aorta.UsRiskProperty x
					where x.TransactionId = rd.TransactionId
					and x.FeedInternalId = rd.FeedInternalId
					and x.policynumber = rd.PolicyNumber
					and x.AddressLine1 = rd.AddressLine1) as RISKLimitStockPP,
				(select max(LimitBIEE)
				FROM EDW_PREPROD.aorta.UsRiskProperty x
					where x.TransactionId = rd.TransactionId
					and x.FeedInternalId = rd.FeedInternalId
					and x.policynumber = rd.PolicyNumber) as RISKLimitBIEE
			INTO #tmp_winepkg_data
			FROM EDW_PREPROD.aorta.UsRiskProperty rd
			INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW att_plcy	
				on att_plcy.plcy_nbr like rd.policynumber + '/%' and 
				convert(DATE,att_plcy.INCEPT__1) = convert(DATE,rd.PolicyEffectiveDate) and
				att_plcy.END_DATE = '12/31/9999'
			INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL on POL.BE_ID = ATT_PLCY.MSTR_PLCY_CD and POL.prod_cd = 'WINEPKG'
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_ATTACH_PRODCODE TAP on POL.prod_cd = TAP.ProdCode
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_TO_ALLOCATE TREATY on TAP.TREATY_ID = TREATY.TREATY_ID and TREATY.TREATY_TYPE = 'Programs Prop XOL'
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_LAYERS TL on TREATY.TREATY_ID = TL.TREATY_ID and TL.LAYER_NUM = 1
			where 
				rd.FeedInternalId = (select max(x.FeedInternalId) from EDW_PREPROD.aorta.UsRiskProperty x where x.PolicyNumber = rd.PolicyNumber) and 
				rd.TransactionId = 
					(select max(z.TransactionId) 
					from EDW_PREPROD.aorta.UsRiskProperty z
					where z.PolicyNumber = rd.PolicyNumber
					and z.FeedInternalId = rd.FeedInternalId
					and z.RiskId = rd.RiskId) and
				POL.POLICY_SOURCE = 'DRAGON' and
				POL.INCEPT__1 between TAP.TREATYEFFDATE and TAP.TREATYEXPDATE and
				POL.INCEPT__1 <= @vdtPeriodDate and not
				    (pol.PLCY_STAT_NAME = 'Cancelled' and isnull((select sum(y.premiumusd) FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT x
																	INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting y ON y.DIRECT_MSTR_PLCY_OID = x.BE_ID
 																	WHERE x.PLCY_NBR = POL.plcy_nbr),0) = 0)

		/******************************************************************************************************************
		Get the addresses to allocate for the WineRE Package product
		*******************************************************************************************************************/

		SELECT TREATY.TREATY_ID,TREATY.TREATY_NAME,TL.LAYER_CEILING as LAYER1_CEILING,pol.prod_cd,pol.plcy_nbr,pol.assrd_name,pol.INCEPT__1 as InceptionDate,
				case when pol.PLCY_STAT_NAME = 'Cancelled' then att_plcy.SUBCANCELLATIONDATE else pol.EXP__1 end as ExpiryDate,
				rd.TransactionId,rd.RiskId,rd.RiskNumber,rd.AddressLine1,rd.City,rd.Subdivision,rd.PostalCode,rd.County,
				case when charindex(' Suite',rd.AddressLine1) > 2 then left(rd.AddressLine1,charindex(' Suite',rd.AddressLine1)-2) 
				     when charindex(' Unit',rd.AddressLine1) > 2 then left(rd.AddressLine1,charindex(' Unit',rd.AddressLine1)-2) 
				     when charindex(', #',rd.AddressLine1) > 1 then left(rd.AddressLine1,charindex(', #',rd.AddressLine1)-1) 
				     when charindex(' #',rd.AddressLine1) > 1 then left(rd.AddressLine1,charindex(' #',rd.AddressLine1)-1) 
				     else rd.AddressLine1 end as Address,rd.FeedInternalId,rd.PolicyNumber
			INTO #tmp_winerepkg_data
			FROM EDW_PREPROD.aorta.UsRiskProperty rd
			INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW att_plcy	
				on att_plcy.plcy_nbr like rd.policynumber + '/%' and 
				convert(DATE,att_plcy.INCEPT__1) = convert(DATE,rd.PolicyEffectiveDate) and
				att_plcy.END_DATE = '12/31/9999'
			INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL on POL.BE_ID = ATT_PLCY.MSTR_PLCY_CD and POL.prod_cd = 'WINEREPKG'
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_ATTACH_PRODCODE TAP on POL.prod_cd = TAP.ProdCode
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_TO_ALLOCATE TREATY on TAP.TREATY_ID = TREATY.TREATY_ID and TREATY.TREATY_TYPE = 'Programs Prop XOL'
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_LAYERS TL on TREATY.TREATY_ID = TL.TREATY_ID and TL.LAYER_NUM = 1
			where 
				rd.FeedInternalId = (select max(x.FeedInternalId) from EDW_PREPROD.aorta.UsRiskProperty x where x.PolicyNumber = rd.PolicyNumber) and 
				rd.TransactionId = 
					(select max(z.TransactionId) 
					from EDW_PREPROD.aorta.UsRiskProperty z
					where z.PolicyNumber = rd.PolicyNumber
					and z.FeedInternalId = rd.FeedInternalId
					and z.RiskId = rd.RiskId) and
				POL.POLICY_SOURCE = 'DRAGON' and
				POL.INCEPT__1 between TAP.TREATYEFFDATE and TAP.TREATYEXPDATE and
				POL.INCEPT__1 <= @vdtPeriodDate and not
				    (pol.PLCY_STAT_NAME = 'Cancelled' and isnull((select sum(y.premiumusd) FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT x
																	INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting y ON y.DIRECT_MSTR_PLCY_OID = x.BE_ID
 																	WHERE x.PLCY_NBR = POL.plcy_nbr),0) = 0)

		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_TREATY_PROGRAM_XOL_WINERY

		SET @vdtProcessDate = '12/31/2013'

		select @vdtMaxWineryPkgExpDate = max(ExpiryDate) from #tmp_winepkg_data
		select @vdtMaxWineREPkgExpDate = max(ExpiryDate) from #tmp_winerepkg_data

        if @vdtMaxWineryPkgExpDate > @vdtMaxWineREPkgExpDate
			SET @vdtWineEndDate = DateAdd(Month, 1, @vdtMaxWineryPkgExpDate - Day(@vdtMaxWineryPkgExpDate) + 1) -1
		else
			SET @vdtWineEndDate = DateAdd(Month, 1, @vdtMaxWineREPkgExpDate - Day(@vdtMaxWineREPkgExpDate) + 1) -1

    ALLOCATEWINEDATELOOP:

		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_WINEPKG_TIV_BY_ADDRESS

		set @v_accounting_period_wine = convert(varchar(4),year(@vdtProcessDate)) + '/' + case when month(@vdtProcessDate) < 10 then '0' else '' end + convert(varchar(2),month(@vdtProcessDate))

		SET @V_LAST_TREATY_ID = 0
		SET @V_LAST_PLCY_NBR = '***'

		/******************************************************************************************************************
		Declare cursor to get the addresses to allocate for the WineryPlus Package product
		*******************************************************************************************************************/

		DECLARE reins_trx_winepkg_addr_cursor CURSOR
		FOR
		select distinct TREATY_ID,plcy_nbr,InceptionDate,AddressLine1,City,Subdivision,Address,
				RISKLimitBuilding,RISKLimitContents,RISKExtraField01,RISKExtraField05,RISKLimitNSPP,RISKLimitStockPP,RISKLimitBIEE
		from #tmp_winepkg_data
		where InceptionDate <= @vdtProcessDate and ExpiryDate > @vdtProcessDate
		order by TREATY_ID asc,plcy_nbr asc,RISKLimitBuilding desc,RISKLimitNSPP desc,RISKLimitStockPP desc,address asc,AddressLine1 asc
								  
		OPEN reins_trx_winepkg_addr_cursor

    ALLOCATEWINEPKGADDRLOOP:

		FETCH NEXT FROM reins_trx_winepkg_addr_cursor INTO @TREATY_ID, @plcy_nbr, @InceptionDate, @AddressLine1, @City, @Subdivision, @Address,
                                                           @RISKLimitBuilding,  @RISKLimitContents, @RISKExtraField01, @RISKExtraField05, @RISKLimitNSPP, @RISKLimitStockPP, @RISKLimitBIEE
                                         
		IF @@FETCH_STATUS <> 0 GOTO ALLOCATEWINEPKGADDRFINISH 
        
		IF @TREATY_ID = @V_LAST_TREATY_ID and @plcy_nbr = @V_LAST_PLCY_NBR
			BEGIN
				SET @RISKLimitBIEE = 0
			END
		ELSE		   
			BEGIN
				SET @V_LAST_TREATY_ID = @TREATY_ID
				SET @V_LAST_PLCY_NBR = @plcy_nbr
			END

		SET @RISKTIV = @RISKLimitBuilding+@RISKLimitContents+@RISKExtraField01+@RISKExtraField05+@RISKLimitBIEE

		if @RISKTIV = 0 GOTO ALLOCATEWINEPKGADDRLOOP

      	/******************************************************************************************************************
		Make sure there is a transaction for this policy to attach allocation to, if not skip for this month
		*******************************************************************************************************************/

		SET @DARWIN_TRX_ID_10 = 0
		SET @COVERAGE_10 = '*'
		SET @AcctPremUSD_10 = 0

        select  top 1

			@DARWIN_TRX_ID_10 = rs.darwin_trx_id,
			@COVERAGE_10 = rs.coverage,
			@AcctPremUSD_10 = rs.premiumusd

        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_AP ON RS.ACCOUNTING_PERIOD_MONTH__ = MT_AP.BE_ID
        WHERE   mpd.PLCY_NBR = @plcy_nbr and rs.premiumusd <> 0 and rs.coverage in ('ALLIED','FIRE','INLAND') and MT_AP.MONTH_CODE <= replace(@v_accounting_period,'/','M')
		order by rs.darwin_trx_id asc,rs.premiumusd desc

		if @AcctPremUSD_10 = 0 GOTO ALLOCATEWINEPKGADDRLOOP

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_WINEPKG_TIV_BY_ADDRESS
			(treaty_id,plcy_nbr,InceptionDate,AddressLine1,City,Subdivision,Address,RISKLimitBuilding,RISKLimitContents,RISKLimitNSPP,RISKLimitBIEE,RISKTIV)
			VALUES (@TREATY_ID,@plcy_nbr,@InceptionDate,@AddressLine1,@City,@Subdivision,@Address,
					@RISKLimitBuilding,@RISKLimitContents,@RISKLimitNSPP,@RISKLimitBIEE,@RISKTIV)
		
		GOTO ALLOCATEWINEPKGADDRLOOP

    ALLOCATEWINEPKGADDRFINISH:

		CLOSE reins_trx_winepkg_addr_cursor
		DEALLOCATE reins_trx_winepkg_addr_cursor
           
		/******************************************************************************************************************
		Declare cursor to get the addresses to allocate for the WineRE product
		*******************************************************************************************************************/

		DECLARE reins_trx_winere_addr_cursor CURSOR
		FOR
		select distinct tmpwinere.TREATY_ID,tmpwinere.plcy_nbr,tmpwinere.InceptionDate,tmpwinere.AddressLine1,tmpwinere.City,tmpwinere.Subdivision,tmpwinere.Address,
				(select sum(case when ISNUMERIC(x.ExtraField10) = 1 then convert(decimal(20,8),x.ExtraField10) else 0 end)
				FROM EDW_PREPROD.aorta.UsRiskProperty x
					where x.TransactionId = tmpwinere.TransactionId
					and x.FeedInternalId = tmpwinere.FeedInternalId
					and x.policynumber = tmpwinere.PolicyNumber
					and x.AddressLine1 = tmpwinere.AddressLine1) as RISKExtraField10
		from #tmp_winerepkg_data tmpwinere
		where InceptionDate <= @vdtProcessDate and ExpiryDate > @vdtProcessDate
		order by TREATY_ID,plcy_nbr,address,AddressLine1
								  
		OPEN reins_trx_winere_addr_cursor

    ALLOCATEWINEREADDRLOOP:

		FETCH NEXT FROM reins_trx_winere_addr_cursor INTO @TREATY_ID, @plcy_nbr, @InceptionDate, @AddressLine1, @City, @Subdivision, @Address, @RISKExtraField10
                                         
		IF @@FETCH_STATUS <> 0 GOTO ALLOCATEWINEREADDRFINISH 
        
		SET @RISKTIV = @RISKExtraField10

		if @RISKTIV = 0 GOTO ALLOCATEWINEREADDRLOOP

      	/******************************************************************************************************************
		Make sure there is a transaction for this policy to attach allocation to, if not skip for this month
		*******************************************************************************************************************/

		SET @DARWIN_TRX_ID_10 = 0
		SET @COVERAGE_10 = '*'
		SET @AcctPremUSD_10 = 0

        select  top 1

			@DARWIN_TRX_ID_10 = rs.darwin_trx_id,
			@COVERAGE_10 = rs.coverage,
			@AcctPremUSD_10 = rs.premiumusd

        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_AP ON RS.ACCOUNTING_PERIOD_MONTH__ = MT_AP.BE_ID
        WHERE   mpd.PLCY_NBR = @plcy_nbr and rs.premiumusd <> 0 and rs.coverage in ('ALLIED','FIRE','INLAND') and MT_AP.MONTH_CODE <= replace(@v_accounting_period,'/','M')
		order by rs.darwin_trx_id asc,rs.premiumusd desc

		if @AcctPremUSD_10 = 0 GOTO ALLOCATEWINEREADDRLOOP

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_WINEPKG_TIV_BY_ADDRESS
			(treaty_id,plcy_nbr,InceptionDate,AddressLine1,City,Subdivision,Address,RISKLimitBuilding,RISKLimitContents,RISKLimitNSPP,RISKLimitBIEE,RISKTIV)
			VALUES (@TREATY_ID,@plcy_nbr,@InceptionDate,@AddressLine1,@City,@Subdivision,@Address,0,0,0,0,@RISKTIV)
		
		GOTO ALLOCATEWINEREADDRLOOP

    ALLOCATEWINEREADDRFINISH:

		CLOSE reins_trx_winere_addr_cursor
		DEALLOCATE reins_trx_winere_addr_cursor
           
		set @v_first_record = 'Y'

		/******************************************************************************************************************
		Declare cursor to get the risks to allocate for the WineryPlus Package and WineRE products
		*******************************************************************************************************************/

		DECLARE reins_trx_winepkg_cursor CURSOR
		FOR
			select risk.TREATY_ID,risk.TREATY_NAME,risk.LAYER1_CEILING,
			       (select TL.LAYER_CEILING from EDW_PREPROD.dbo.LOOKUP_TREATY_LAYERS TL where risk.TREATY_ID = TL.TREATY_ID and TL.LAYER_NUM = 2) as LAYER2_CEILING,
			       (select TL.LAYER_CEILING from EDW_PREPROD.dbo.LOOKUP_TREATY_LAYERS TL where risk.TREATY_ID = TL.TREATY_ID and TL.LAYER_NUM = 3) as LAYER3_CEILING,
			       (select TL.LAYER_CEILING from EDW_PREPROD.dbo.LOOKUP_TREATY_LAYERS TL where risk.TREATY_ID = TL.TREATY_ID and TL.LAYER_NUM = 4) as LAYER4_CEILING,
				   risk.prod_cd,risk.plcy_nbr,risk.assrd_name,risk.InceptionDate,risk.ExpiryDate,risk.AddressLine1,risk.City,risk.Subdivision,risk.address,
				   risk.RISKLimitBuilding,risk.RISKLimitContents,risk.RISKLimitBIEE,risk.RISKTIV,
				  (select sum(RISKLimitBuilding)
					FROM EDW_PREPROD.dbo.LOOKUP_WINEPKG_TIV_BY_ADDRESS x
					  where x.TREATY_ID = risk.TREATY_ID
					  and x.address = risk.address
					  and x.City = risk.City
					  and x.Subdivision = risk.Subdivision) as ADDRLimitBuilding,
				  (select sum(RISKLimitContents)
					FROM EDW_PREPROD.dbo.LOOKUP_WINEPKG_TIV_BY_ADDRESS x
					  where x.TREATY_ID = risk.TREATY_ID
					  and x.address = risk.address
					  and x.City = risk.City
					  and x.Subdivision = risk.Subdivision) as ADDRLimitContents,
				  (select sum(RISKLimitBIEE)
					FROM EDW_PREPROD.dbo.LOOKUP_WINEPKG_TIV_BY_ADDRESS x
					  where x.TREATY_ID = risk.TREATY_ID
					  and x.address = risk.address
					  and x.City = risk.City
					  and x.Subdivision = risk.Subdivision) as ADDRLimitBIEE,
				  (select sum(RISKTIV)
					FROM EDW_PREPROD.dbo.LOOKUP_WINEPKG_TIV_BY_ADDRESS x
					  where x.TREATY_ID = risk.TREATY_ID
					  and x.address = risk.address
					  and x.City = risk.City
					  and x.Subdivision = risk.Subdivision) as ADDRTIV
		    from (

			SELECT TREATY.TREATY_ID,TREATY.TREATY_NAME,TL.LAYER_CEILING as LAYER1_CEILING,pol.prod_cd,pol.plcy_nbr,pol.assrd_name,pol.INCEPT__1 as InceptionDate,pol.EXP__1 as ExpiryDate,
				   rd.AddressLine1,rd.City,rd.Subdivision,rd.Address,rd.RISKLimitBuilding,rd.RISKLimitContents,rd.RISKLimitBIEE,rd.RISKTIV
			  FROM EDW_PREPROD.dbo.LOOKUP_WINEPKG_TIV_BY_ADDRESS rd
				INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW att_plcy	
					on att_plcy.plcy_nbr = rd.plcy_nbr and att_plcy.END_DATE = '12/31/9999'
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL on POL.BE_ID = ATT_PLCY.MSTR_PLCY_CD
				INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_TO_ALLOCATE TREATY on rd.TREATY_ID = TREATY.TREATY_ID
				INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_LAYERS TL on TREATY.TREATY_ID = TL.TREATY_ID and TL.LAYER_NUM = 1
			) risk
			order by risk.TREATY_ID,risk.Address,risk.City,risk.Subdivision,risk.plcy_nbr,risk.AddressLine1
						  
		OPEN reins_trx_winepkg_cursor

    ALLOCATEWINEPKGLOOP:

		FETCH NEXT FROM reins_trx_winepkg_cursor INTO @TREATY_ID, @TREATY_NAME, @LAYER1_CEILING, @LAYER2_CEILING, @LAYER3_CEILING, @LAYER4_CEILING, 
                                                      @prod_cd, @plcy_nbr, @assrd_name, @InceptionDate, @ExpiryDate, @AddressLine1, @City, @Subdivision, @Address,
                                                      @RISKLimitBuilding, @RISKLimitContents, @RISKLimitBIEE, @RISKTIV, @ADDRLimitBuilding, @ADDRLimitContents, @ADDRLimitBIEE, @ADDRTIV
                                         
		IF @@FETCH_STATUS <> 0 GOTO ALLOCATEWINEPKGFINISH 
        
		IF @ADDRTIV <= @LAYER1_CEILING GOTO ALLOCATEWINEPKGLOOP

		IF @v_first_record = 'Y'
			BEGIN
				set @v_first_record = 'N'
				GOTO ALLOCATEWINEPKGNEWITEM
			END
				
		IF @TREATY_ID = @V_LAST_TREATY_ID and 
		   @Address = @V_LAST_ADDRESS and
		   @City = @V_LAST_CITY and
		   @Subdivision = @V_LAST_SUBDIVISION
			BEGIN
				GOTO ALLOCATEWINEPKGALLOCITEM
			END
		   
    ALLOCATEWINEPKGNEWITEM:

		SET @V_LAST_TREATY_ID = @TREATY_ID
		SET @V_LAST_ADDRESS = @Address
		SET @V_LAST_CITY = @City
		SET @V_LAST_SUBDIVISION = @Subdivision

		set @v_state_group = 0
		set @v_alloc_pct = 0
		set @v_alloc_pct2 = 0

		SELECT @v_alloc_pct = Premallocpct
		FROM EDW_PREPROD.dbo.LOOKUP_WINEPKG_ALLOC_PCT
		where TREATY_ID = @V_LAST_TREATY_ID
		and StateGroup = @v_state_group
		and Limit2 = @LAYER2_CEILING

		if @v_alloc_pct = 0 GOTO ALLOCATEWINEPKGLOOP

		SELECT @v_alloc_pct2 = Premallocpct
		FROM EDW_PREPROD.dbo.LOOKUP_WINEPKG_ALLOC_PCT
		where TREATY_ID = @V_LAST_TREATY_ID
		and StateGroup = @v_state_group
		and Limit2 = @LAYER3_CEILING

		if @v_alloc_pct2 = 0 GOTO ALLOCATEWINEPKGLOOP

		if @ADDRTIV > @LAYER2_CEILING
			BEGIN
				SET @v_limit = @LAYER2_CEILING - @LAYER1_CEILING
			END
		else
			BEGIN
				SET @v_limit = @ADDRTIV - @LAYER1_CEILING
			END

		set @v_limit_adj = @v_limit / 100
		set @v_limit_ceded = @v_limit_adj * @v_alloc_pct
		set @v_addr_layer1_premium = round(@v_limit_ceded/12,2)

		if @ADDRTIV <= @LAYER2_CEILING
			BEGIN
				SET @v_addr_layer2_premium = 0
				GOTO ALLOCATEWINEPKGALLOCITEM
			END

		if @ADDRTIV > @LAYER3_CEILING
			BEGIN
				SET @v_limit = @LAYER3_CEILING - @LAYER2_CEILING
			END
		else
			BEGIN
				SET @v_limit = @ADDRTIV - @LAYER2_CEILING
			END

		set @v_limit_adj = @v_limit / 100
		set @v_limit_ceded = @v_limit_adj * @v_alloc_pct2
		set @v_addr_layer2_premium = round(@v_limit_ceded/12,2)

		SET @v_alloc_tiv = 0
		SET @v_alloc_layer1_premium = 0
		SET @v_alloc_layer2_premium = 0

    ALLOCATEWINEPKGALLOCITEM:

		SET @V_LAST_PLCY_NBR = @plcy_nbr

		SET @v_alloc_tiv = @v_alloc_tiv + @RISKTIV

		if @v_alloc_tiv = @ADDRTIV
			BEGIN
				SET @v_layer1_premium = @v_addr_layer1_premium - @v_alloc_layer1_premium
				SET @v_layer2_premium = @v_addr_layer2_premium - @v_alloc_layer2_premium
			END
		else
			BEGIN
				SET @v_layer1_premium = round(@v_addr_layer1_premium * (@RISKTIV / @ADDRTIV),2)
				SET @v_layer2_premium = round(@v_addr_layer2_premium * (@RISKTIV / @ADDRTIV),2)
			END

		SET @v_ceded_premium = @v_layer1_premium + @v_layer2_premium

		set @v_rows_processed = @v_rows_processed + 1

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_PROGRAM_XOL_WINERY
			(AccountingPeriod,treaty_id,prod_cd,plcy_nbr,assrd_name,InceptionDate,ExpiryDate,Address,City,State,
			 LimitBuilding,LimitContents,LimitBIEE,TotalTIV,ceded_premium,layer1_prm_usd,layer2_prm_usd,rate_layer1,rate_layer2)
			VALUES (@v_accounting_period_wine,@TREATY_ID,@prod_cd,@plcy_nbr,@assrd_name,@InceptionDate,@ExpiryDate,@Address,@City,@Subdivision,
					@RISKLimitBuilding,@RISKLimitContents,@RISKLimitBIEE,@RISKTIV,@v_ceded_premium,@v_layer1_premium,@v_layer2_premium,@v_alloc_pct,@v_alloc_pct2)
		
		SET @v_alloc_layer1_premium = @v_alloc_layer1_premium + @v_layer1_premium
		SET @v_alloc_layer2_premium = @v_alloc_layer2_premium + @v_layer2_premium

		GOTO ALLOCATEWINEPKGLOOP

    ALLOCATEWINEPKGFINISH:

		CLOSE reins_trx_winepkg_cursor
		DEALLOCATE reins_trx_winepkg_cursor
           
		SET @vdtProcessDate = DateAdd(Month, 1, @vdtProcessDate)

		SET @vdtProcessDate = DateAdd(Month, 1, @vdtProcessDate - Day(@vdtProcessDate) + 1) -1

		if @vdtProcessDate <= @vdtWineEndDate
			goto ALLOCATEWINEDATELOOP

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_PROGRAM_XOL_ALLOCATION
			(AccountingPeriod,treaty_id,prod_cd,plcy_nbr,assrd_name,InceptionDate,ExpiryDate,Address,City,State,PostalCode,County,CoastalDistance,
			 LimitBuilding,LimitContents,LimitBIEE,TotalTIV,ceded_premium,layer1_prm_usd,layer2_prm_usd,rate_layer1,rate_layer2)
		select 
			@v_accounting_period,
			treaty_id,
			prod_cd,
			plcy_nbr,
			assrd_name,
			InceptionDate,
			ExpiryDate,
			Address,
			City,
			State,
			PostalCode,
			County,
			CoastalDistance,
			LimitBuilding,
			LimitContents,
			LimitBIEE,
			TotalTIV,
			sum(ceded_premium) as ceded_premium,
			sum(layer1_prm_usd) as layer1_prm_usd,
			sum(layer2_prm_usd) as layer2_prm_usd,
			rate_layer1,
			rate_layer2
		from EDW_PREPROD.dbo.LOOKUP_TREATY_PROGRAM_XOL_WINERY
		group by
			treaty_id,
			prod_cd,
			plcy_nbr,
			assrd_name,
			InceptionDate,
			ExpiryDate,
			Address,
			City,
			State,
			PostalCode,
			County,
			CoastalDistance,
			LimitBuilding,
			LimitContents,
			LimitBIEE,
			TotalTIV,
			rate_layer1,
			rate_layer2
		order by treaty_id,plcy_nbr,Address,City,State

		/******************************************************************************************************************
		Declare cursor to get the allocated premium needed to be inserted into EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
		*******************************************************************************************************************/

		DECLARE reins_trx_alloc_cursor CURSOR
		FOR
			SELECT treaty_id,prod_cd,plcy_nbr
				  ,sum(ceded_premium_cm) as ceded_premium_cm
				  ,sum(layer1_prm_usd_cm) as layer1_prm_usd_cm
				  ,sum(layer2_prm_usd_cm) as layer2_prm_usd_cm
				  ,sum(ceded_premium_lm) as ceded_premium_lm
				  ,sum(layer1_prm_usd_lm) as layer1_prm_usd_lm
				  ,sum(layer2_prm_usd_lm) as layer2_prm_usd_lm from (
			SELECT treaty_id,prod_cd,plcy_nbr,
			       ceded_premium as ceded_premium_cm,layer1_prm_usd as layer1_prm_usd_cm,layer2_prm_usd as layer2_prm_usd_cm,
			       0 as ceded_premium_lm,0 as layer1_prm_usd_lm,0 as layer2_prm_usd_lm
			  FROM EDW_PREPROD.dbo.LOOKUP_TREATY_PROGRAM_XOL_ALLOCATION
			  where AccountingPeriod = @v_accounting_period
			UNION ALL
			SELECT treaty_id,prod_cd,plcy_nbr,
			       0 as ceded_premium_cm,0 as layer1_prm_usd_cm,0 as layer2_prm_usd_cm,
			       ceded_premium as ceded_premium_lm,layer1_prm_usd as layer1_prm_usd_lm,layer2_prm_usd as layer2_prm_usd_lm
			  FROM EDW_PREPROD.dbo.LOOKUP_TREATY_PROGRAM_XOL_ALLOCATION
			  where AccountingPeriod = @v_accounting_period_lm) allocs
			group by treaty_id,prod_cd,plcy_nbr
			order by 1,2,3

		OPEN reins_trx_alloc_cursor

    ALLOCATEINSERTLOOP:

		FETCH NEXT FROM reins_trx_alloc_cursor INTO @TREATY_ID, @prod_cd, @plcy_nbr, 
		                                            @v_ceded_premium_cm, @v_layer1_premium_cm, @v_layer2_premium_cm,
		                                            @v_ceded_premium_lm, @v_layer1_premium_lm, @v_layer2_premium_lm
                                         
		IF @@FETCH_STATUS <> 0 GOTO ALLOCATEINSERTFINISH 
        
		IF @v_ceded_premium_cm  = @v_ceded_premium_lm  and
		   @v_layer1_premium_cm = @v_layer1_premium_lm and
		   @v_layer2_premium_cm = @v_layer2_premium_lm
			BEGIN
				GOTO ALLOCATEINSERTLOOP
			END
		
		SET @v_trx_being_processed = convert(varchar(40),@TREATY_ID) + '-' + @prod_cd + '-' + @plcy_nbr
        
		IF @v_ceded_premium_lm = 0
			BEGIN
				GOTO ALLOCATEINSERTNEWPREM
			END

		DECLARE reins_trx_reverse_cursor CURSOR
		FOR
			SELECT 
				   alloctrx.AUDIT_NBR
				  ,alloctrx.STATSHEADERSEQ
				  ,alloctrx.StatsSecSeq
				  ,alloctrx.StatsAmtSeq
				  ,alloctrx.StatsPostingSeq
				  ,alloctrx.StatsLedgerSeq
				  ,alloctrx.OriginalCurrencyCode
				  ,sum(alloctrx.fac_prm_usd)*-1 as fac_prm_usd
				  ,sum(alloctrx.transaction_prm_usd)*-1 as transaction_prm_usd
				  ,sum(alloctrx.layer1_prm_usd)*-1 as layer1_prm_usd
				  ,sum(alloctrx.layer2_prm_usd)*-1 as layer2_prm_usd
				  ,sum(alloctrx.layer3_prm_usd)*-1 as layer3_prm_usd
				  ,sum(alloctrx.layer4_prm_usd)*-1 as layer4_prm_usd
				  ,sum(alloctrx.fac_prm_orig)*-1 as fac_prm_orig
				  ,sum(alloctrx.transaction_prm_orig)*-1 as transaction_prm_orig
				  ,sum(alloctrx.layer1_prm_orig)*-1 as layer1_prm_orig
				  ,sum(alloctrx.layer2_prm_orig)*-1 as layer2_prm_orig
				  ,sum(alloctrx.layer3_prm_orig)*-1 as layer3_prm_orig
				  ,sum(alloctrx.layer4_prm_orig)*-1 as layer4_prm_orig

			  FROM  EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM alloctrx INNER JOIN
					EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RS 
					  ON alloctrx.AUDIT_NBR = RS.AUDIT_NBR and
						 alloctrx.STATSHEADERSEQ = RS.STATSHEADERSEQ and
						 alloctrx.StatsSecSeq = RS.StatsSecSeq and
						 alloctrx.StatsAmtSeq = RS.StatsAmtSeq and
						 alloctrx.StatsPostingSeq = RS.StatsPostingSeq INNER JOIN
					EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY ON RS.DIRECT_MSTR_PLCY_OID=MAP_POLICY.BE_ID
			where alloctrx.TREATY_ID = @TREATY_ID and alloctrx.AccountingPeriod <= @v_accounting_period_lm and MAP_POLICY.PLCY_NBR = @plcy_nbr
			group by alloctrx.AUDIT_NBR,alloctrx.STATSHEADERSEQ,alloctrx.StatsSecSeq,alloctrx.StatsAmtSeq,alloctrx.StatsPostingSeq,alloctrx.StatsLedgerSeq,alloctrx.OriginalCurrencyCode
			order by alloctrx.AUDIT_NBR,alloctrx.STATSHEADERSEQ,alloctrx.StatsSecSeq,alloctrx.StatsAmtSeq,alloctrx.StatsPostingSeq

		OPEN reins_trx_reverse_cursor

    ALLOCATEINSERTREVERSELOOP:

		FETCH NEXT FROM reins_trx_reverse_cursor INTO @AUDIT_NBR_10, @STATSHEADERSEQ_10, @StatsSecSeq_10, @StatsAmtSeq_10, @StatsPostingSeq_10, @StatsLedgerSeq_10, @OriginalCurrencyCode_10,
		                                              @FacPremUSD, @AcctPremUSD_10, @v_layer1_premium_usd, @v_layer2_premium_usd, @v_layer3_premium_usd, @v_layer4_premium_usd,
		                                              @FacPremOrig, @AcctPremOrig_10, @v_layer1_premium_orig, @v_layer2_premium_orig, @v_layer3_premium_orig, @v_layer4_premium_orig

		IF @@FETCH_STATUS <> 0 GOTO ALLOCATEINSERTREVERSEFINISH 
        
		set @v_rows_processed = @v_rows_processed + 1

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			(AUDIT_NBR,STATSHEADERSEQ,StatsSecSeq,StatsAmtSeq,StatsPostingSeq,StatsLedgerSeq,AccountingPeriod,treaty_id,
			 automated_yn,fac_indicator_yn,fac_prm_usd,transaction_prm_usd,layer1_prm_usd,layer2_prm_usd,layer3_prm_usd,layer4_prm_usd,
			 OriginalCurrencyCode,fac_prm_orig,transaction_prm_orig,layer1_prm_orig,layer2_prm_orig,layer3_prm_orig,layer4_prm_orig,insert_datetime)
			VALUES (@AUDIT_NBR_10,@STATSHEADERSEQ_10,@StatsSecSeq_10,@StatsAmtSeq_10,@StatsPostingSeq_10,@StatsLedgerSeq_10,@v_accounting_period,@TREATY_ID,
					'Y','N',@FacPremUSD,@AcctPremUSD_10,@v_layer1_premium_usd,@v_layer2_premium_usd,@v_layer3_premium_usd,@v_layer4_premium_usd,
					@OriginalCurrencyCode_10,@FacPremOrig,@AcctPremOrig_10,@v_layer1_premium_orig,@v_layer2_premium_orig,@v_layer3_premium_orig,
					@v_layer4_premium_orig,getdate()) 

		GOTO ALLOCATEINSERTREVERSELOOP

	ALLOCATEINSERTREVERSEFINISH:

		CLOSE reins_trx_reverse_cursor
		DEALLOCATE reins_trx_reverse_cursor
           
	ALLOCATEINSERTNEWPREM:

		SET @DARWIN_TRX_ID_10 = 0
		SET @COVERAGE_10 = '*'
		SET @AcctPremUSD_10 = 0
		SET @AcctPremOrig_10 = 0

        select  top 1

			@AUDIT_NBR_10 = rs.AUDIT_NBR,
			@STATSHEADERSEQ_10 = rs.STATSHEADERSEQ,
			@StatsSecSeq_10 = rs.StatsSecSeq,
			@StatsAmtSeq_10 = rs.StatsAmtSeq,
			@StatsPostingSeq_10 = rs.StatsPostingSeq,
			@StatsLedgerSeq_10 = rs.StatsLedgerSeq,
			@DARWIN_TRX_ID_10 = rs.darwin_trx_id,
			@COVERAGE_10 = rs.coverage,
			@AcctPremUSD_10 = rs.premiumusd,
			@AcctPremOrig_10 = rs.premium,
			@OriginalCurrencyCode_10 = MAP_ORIG_CURRENCY.ORIG_CURR_CD

        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_AP ON RS.ACCOUNTING_PERIOD_MONTH__ = MT_AP.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIG_CURRENCY ON RS.ORIG_ORIG_CURR_OID=MAP_ORIG_CURRENCY.BE_ID AND MAP_ORIG_CURRENCY.END_DATE ='12/31/9999'
        WHERE   mpd.PLCY_NBR = @plcy_nbr and rs.premiumusd <> 0 and rs.coverage = 'FIRE' and MT_AP.MONTH_CODE <= replace(@v_accounting_period,'/','M')
		order by rs.darwin_trx_id asc,rs.premiumusd desc

		SET @DARWIN_TRX_ID_20 = 0
		SET @COVERAGE_20 = '*'
		SET @AcctPremUSD_20 = 0
		SET @AcctPremOrig_20 = 0

        select  top 1

			@AUDIT_NBR_20 = rs.AUDIT_NBR,
			@STATSHEADERSEQ_20 = rs.STATSHEADERSEQ,
			@StatsSecSeq_20 = rs.StatsSecSeq,
			@StatsAmtSeq_20 = rs.StatsAmtSeq,
			@StatsPostingSeq_20 = rs.StatsPostingSeq,
			@StatsLedgerSeq_20 = rs.StatsLedgerSeq,
			@DARWIN_TRX_ID_20 = rs.darwin_trx_id,
			@COVERAGE_20 = rs.coverage,
			@AcctPremUSD_20 = rs.premiumusd,
			@AcctPremOrig_20 = rs.premium,
			@OriginalCurrencyCode_20 = MAP_ORIG_CURRENCY.ORIG_CURR_CD

        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_AP ON RS.ACCOUNTING_PERIOD_MONTH__ = MT_AP.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIG_CURRENCY ON RS.ORIG_ORIG_CURR_OID=MAP_ORIG_CURRENCY.BE_ID AND MAP_ORIG_CURRENCY.END_DATE ='12/31/9999'
        WHERE   mpd.PLCY_NBR = @plcy_nbr and rs.premiumusd <> 0 and rs.coverage = 'ALLIED' and MT_AP.MONTH_CODE <= replace(@v_accounting_period,'/','M')
		order by rs.darwin_trx_id asc,rs.premiumusd desc

		SET @DARWIN_TRX_ID_90 = 0
		SET @COVERAGE_90 = '*'
		SET @AcctPremUSD_90 = 0
		SET @AcctPremOrig_90 = 0

        select  top 1

			@AUDIT_NBR_90 = rs.AUDIT_NBR,
			@STATSHEADERSEQ_90 = rs.STATSHEADERSEQ,
			@StatsSecSeq_90 = rs.StatsSecSeq,
			@StatsAmtSeq_90 = rs.StatsAmtSeq,
			@StatsPostingSeq_90 = rs.StatsPostingSeq,
			@StatsLedgerSeq_90 = rs.StatsLedgerSeq,
			@DARWIN_TRX_ID_90 = rs.darwin_trx_id,
			@COVERAGE_90 = rs.coverage,
			@AcctPremUSD_90 = rs.premiumusd,
			@AcctPremOrig_90 = rs.premium,
			@OriginalCurrencyCode_90 = MAP_ORIG_CURRENCY.ORIG_CURR_CD

        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_AP ON RS.ACCOUNTING_PERIOD_MONTH__ = MT_AP.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIG_CURRENCY ON RS.ORIG_ORIG_CURR_OID=MAP_ORIG_CURRENCY.BE_ID AND MAP_ORIG_CURRENCY.END_DATE ='12/31/9999'
        WHERE   mpd.PLCY_NBR = @plcy_nbr and rs.premiumusd <> 0 and rs.coverage = 'INLAND' and MT_AP.MONTH_CODE <= replace(@v_accounting_period,'/','M')
		order by rs.darwin_trx_id asc,rs.premiumusd desc

		SET @AcctPremUSD = @AcctPremUSD_10 + @AcctPremUSD_20 + @AcctPremUSD_90

		if @AcctPremUSD = 0
		BEGIN
			SET @v_log_message = 'Unable to locate transaction to attach allocation'
			GOTO ALLOCATEWRITELOG
		END
		
		SET @v_ceded_premium_90 = round(@v_ceded_premium_cm * (@AcctPremUSD_90 / @AcctPremUSD),2)
		SET @v_ceded_premium_20 = round(@v_ceded_premium_cm * (@AcctPremUSD_20 / @AcctPremUSD),2)
		SET @v_ceded_premium_10 = @v_ceded_premium_cm - @v_ceded_premium_20 - @v_ceded_premium_90

		SET @v_layer1_premium_90 = round(@v_layer1_premium_cm * (@AcctPremUSD_90 / @AcctPremUSD),2)
		SET @v_layer1_premium_20 = round(@v_layer1_premium_cm * (@AcctPremUSD_20 / @AcctPremUSD),2)
		SET @v_layer1_premium_10 = @v_layer1_premium_cm - @v_layer1_premium_20 - @v_layer1_premium_90

		SET @v_layer2_premium_90 = @v_ceded_premium_90 - @v_layer1_premium_90
		SET @v_layer2_premium_20 = @v_ceded_premium_20 - @v_layer1_premium_20
		SET @v_layer2_premium_10 = @v_ceded_premium_10 - @v_layer1_premium_10

		if @v_ceded_premium_10 <> 0
		BEGIN
			SET @v_layer1_premium_usd = @AcctPremUSD_10 - @v_layer1_premium_10 - @v_layer2_premium_10
			SET @v_layer2_premium_usd = @v_layer1_premium_10
			SET @v_layer3_premium_usd = @v_layer2_premium_10
			SET @v_layer4_premium_usd = 0
			SET @v_layer2_premium_orig = round(@v_layer1_premium_10 * (@AcctPremOrig_10 / @AcctPremUSD_10),2)
			SET @v_layer3_premium_orig = round(@v_layer2_premium_10 * (@AcctPremOrig_10 / @AcctPremUSD_10),2)
			SET @v_layer1_premium_orig = @AcctPremOrig_10 - @v_layer2_premium_orig - @v_layer3_premium_orig
			SET @v_layer4_premium_orig = 0
			set @v_rows_processed = @v_rows_processed + 1
			INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
				(AUDIT_NBR,STATSHEADERSEQ,StatsSecSeq,StatsAmtSeq,StatsPostingSeq,StatsLedgerSeq,AccountingPeriod,treaty_id,
				 automated_yn,fac_indicator_yn,fac_prm_usd,transaction_prm_usd,layer1_prm_usd,layer2_prm_usd,layer3_prm_usd,layer4_prm_usd,
				 OriginalCurrencyCode,fac_prm_orig,transaction_prm_orig,layer1_prm_orig,layer2_prm_orig,layer3_prm_orig,layer4_prm_orig,insert_datetime)
				VALUES (@AUDIT_NBR_10,@STATSHEADERSEQ_10,@StatsSecSeq_10,@StatsAmtSeq_10,@StatsPostingSeq_10,@StatsLedgerSeq_10,@v_accounting_period,@TREATY_ID,
						'Y','N',0,@AcctPremUSD_10,@v_layer1_premium_usd,@v_layer2_premium_usd,@v_layer3_premium_usd,@v_layer4_premium_usd,
						@OriginalCurrencyCode_10,0,@AcctPremOrig_10,@v_layer1_premium_orig,@v_layer2_premium_orig,@v_layer3_premium_orig,
						@v_layer4_premium_orig,getdate()) 
		END
		
		if @v_ceded_premium_20 <> 0
		BEGIN
			SET @v_layer1_premium_usd = @AcctPremUSD_20 - @v_layer1_premium_20 - @v_layer2_premium_20
			SET @v_layer2_premium_usd = @v_layer1_premium_20
			SET @v_layer3_premium_usd = @v_layer2_premium_20
			SET @v_layer4_premium_usd = 0
			SET @v_layer2_premium_orig = round(@v_layer1_premium_20 * (@AcctPremOrig_20 / @AcctPremUSD_20),2)
			SET @v_layer3_premium_orig = round(@v_layer2_premium_20 * (@AcctPremOrig_20 / @AcctPremUSD_20),2)
			SET @v_layer1_premium_orig = @AcctPremOrig_20 - @v_layer2_premium_orig - @v_layer3_premium_orig
			SET @v_layer4_premium_orig = 0
			set @v_rows_processed = @v_rows_processed + 1
			INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
				(AUDIT_NBR,STATSHEADERSEQ,StatsSecSeq,StatsAmtSeq,StatsPostingSeq,StatsLedgerSeq,AccountingPeriod,treaty_id,
				 automated_yn,fac_indicator_yn,fac_prm_usd,transaction_prm_usd,layer1_prm_usd,layer2_prm_usd,layer3_prm_usd,layer4_prm_usd,
				 OriginalCurrencyCode,fac_prm_orig,transaction_prm_orig,layer1_prm_orig,layer2_prm_orig,layer3_prm_orig,layer4_prm_orig,insert_datetime)
				VALUES (@AUDIT_NBR_20,@STATSHEADERSEQ_20,@StatsSecSeq_20,@StatsAmtSeq_20,@StatsPostingSeq_20,@StatsLedgerSeq_20,@v_accounting_period,@TREATY_ID,
						'Y','N',0,@AcctPremUSD_20,@v_layer1_premium_usd,@v_layer2_premium_usd,@v_layer3_premium_usd,@v_layer4_premium_usd,
						@OriginalCurrencyCode_20,0,@AcctPremOrig_20,@v_layer1_premium_orig,@v_layer2_premium_orig,@v_layer3_premium_orig,
						@v_layer4_premium_orig,getdate()) 
		END
		
		if @v_ceded_premium_90 <> 0
		BEGIN
			SET @v_layer1_premium_usd = @AcctPremUSD_90 - @v_layer1_premium_90 - @v_layer2_premium_90
			SET @v_layer2_premium_usd = @v_layer1_premium_90
			SET @v_layer3_premium_usd = @v_layer2_premium_90
			SET @v_layer4_premium_usd = 0
			SET @v_layer2_premium_orig = round(@v_layer1_premium_90 * (@AcctPremOrig_90 / @AcctPremUSD_90),2)
			SET @v_layer3_premium_orig = round(@v_layer2_premium_90 * (@AcctPremOrig_90 / @AcctPremUSD_90),2)
			SET @v_layer1_premium_orig = @AcctPremOrig_90 - @v_layer2_premium_orig - @v_layer3_premium_orig
			SET @v_layer4_premium_orig = 0
			set @v_rows_processed = @v_rows_processed + 1
			INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
				(AUDIT_NBR,STATSHEADERSEQ,StatsSecSeq,StatsAmtSeq,StatsPostingSeq,StatsLedgerSeq,AccountingPeriod,treaty_id,
				 automated_yn,fac_indicator_yn,fac_prm_usd,transaction_prm_usd,layer1_prm_usd,layer2_prm_usd,layer3_prm_usd,layer4_prm_usd,
				 OriginalCurrencyCode,fac_prm_orig,transaction_prm_orig,layer1_prm_orig,layer2_prm_orig,layer3_prm_orig,layer4_prm_orig,insert_datetime)
				VALUES (@AUDIT_NBR_90,@STATSHEADERSEQ_90,@StatsSecSeq_90,@StatsAmtSeq_90,@StatsPostingSeq_90,@StatsLedgerSeq_90,@v_accounting_period,@TREATY_ID,
						'Y','N',0,@AcctPremUSD_90,@v_layer1_premium_usd,@v_layer2_premium_usd,@v_layer3_premium_usd,@v_layer4_premium_usd,
						@OriginalCurrencyCode_90,0,@AcctPremOrig_90,@v_layer1_premium_orig,@v_layer2_premium_orig,@v_layer3_premium_orig,
						@v_layer4_premium_orig,getdate()) 
		END
		
		GOTO ALLOCATEINSERTLOOP

    ALLOCATEWRITELOG:

		set @v_wrote_log_data = 'Y'
		
		INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATION_LOG
			(time_stamp,procedure_name,transaction_id,error_message)
			VALUES (getdate(),@v_process_name,@v_trx_being_processed,@v_log_message) 
		
		GOTO ALLOCATEINSERTLOOP

    ALLOCATEINSERTFINISH:

		CLOSE reins_trx_alloc_cursor
		DEALLOCATE reins_trx_alloc_cursor
           
		if @v_wrote_log_data = 'N'
			BEGIN
				SET @v_user_message = 'All transations will allocate successfully for period: ' + @v_accounting_period
			END
		ELSE
			BEGIN
				SET @v_user_message = 'There are transactions that will not allocate successfully for period: ' + @v_accounting_period
			END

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

