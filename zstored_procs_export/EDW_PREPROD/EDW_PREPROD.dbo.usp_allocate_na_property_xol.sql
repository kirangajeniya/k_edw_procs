-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_allocate_na_property_xol


CREATE PROCEDURE dbo.usp_allocate_na_property_xol
	@Period VARCHAR(10)
AS 

/*
 *	Name:			dbo.usp_allocate_na_property_xol
 *	Author:			Tom Pickrell
 *	Date:			2017-06-26
 *	Description:	
 *	Revision:		2017-07-25 Update Original Currency allocation to use USD amount if currency = USD, or multiply USD allocation by exchange rate
 *	                2018-06-20 Add code for 2018 treaty
 *	                2019-05-23 Extend 2018 treaty to 4/30/19 for Inland marine and Programs 15xs10 layer
 *					2020-03-13 - Add codes 'RD109','RD110','RD111'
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
        @v_accounting_period VARCHAR(8) ,
        @v_accounting_period_lm VARCHAR(8) ,
        @v_log_message VARCHAR(4000) ,
        @v_trx_being_processed varchar(255) ,
        @v_wrote_log_data char(1) 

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
		
		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_SUBJECT_PREMIUM

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_SUBJECT_PREMIUM
				   (TREATY_ID
				   ,TREATY_NAME
				   ,POLICY_SOURCE
				   ,PLCY_NBR
				   ,ASSRD_NAME
				   ,TransactionBranchGroup
				   ,TXN_BRCH_CD
				   ,TXN_BRCH_NAME
				   ,BRKRGRP_NAME
				   ,policyeffdate
				   ,policyexpdate
				   ,TRANSACTION_LINE_OF_BUSIN
				   ,TRANSACTION_LOB_NAME
				   ,DR_SUBPROGRAM
				   ,Category
				   ,AcctPremUSD
				   ,AcctPremOrig
				   ,FacPremUSD
				   ,FacPremOrig
				   ,MBTreatyPremUSD
				   ,MBTreatyPremOrig
				   ,Layer2USDAllocPct
				   ,Layer2OrigAllocPct
				   ,Layer3USDAllocPct
				   ,Layer3OrigAllocPct
				   ,Layer2PremUSD
				   ,Layer2PremOrig
				   ,Layer3PremUSD
				   ,Layer3PremOrig)

		SELECT attpols.TREATY_ID
		      ,attpols.TREATY_NAME
		      ,attpols.POLICY_SOURCE
		      ,attpols.PLCY_NBR
		      ,mpd.ASSRD_NAME
		      ,attpols.TransactionBranchGroup
		      ,attpols.TXN_BRCH_CD
		      ,branch.TXN_BRCH_NAME
		      ,attpols.BRKRGRP_NAME
		      ,attpols.policyeffdate
		      ,attpols.policyexpdate
		      ,attpols.TRANSACTION_LINE_OF_BUSIN
		      ,lob.TRANSACTION_LOB_NAME
		      ,attpols.DR_SUBPROGRAM
		      ,attpols.Category
		      ,sum(AcctPremUSD) as AcctPremUSD
		      ,sum(AcctPremOrig) as AcctPremOrig
		      ,0
		      ,0
		      ,0
		      ,0
		      ,0
		      ,0
		      ,0
		      ,0
		      ,0
		      ,0
		      ,0
		      ,0
		from (SELECT TREATY_ID
		            ,TREATY_NAME
		            ,POLICY_SOURCE
		            ,TransactionBranchGroup
		            ,TXN_BRCH_CD
		            ,TXN_PROD_DEPT_CD
		            ,TRANSACTION_LINE_OF_BUSIN
		            ,PLCY_NBR
		            ,policyeffdate
		            ,policyexpdate
		            ,OriginalCurrencyCode
		            ,ISNULL(DR_SUBPROGRAM,'Uncoded') as DR_SUBPROGRAM
		            ,ISNULL(BRKRGRP_NAME,'Uncoded') as BRKRGRP_NAME
		            ,case when TXN_PROD_DEPT_CD = 'C5' then 'Programs'
		                  when TXN_PROD_DEPT_CD = 'IM' then 'Inland Marine'
		                  when TXN_PROD_DEPT_CD = 'P1' and TransactionBranchGroup = 'USA' then 'Gen Prop - US'
		                  when TXN_PROD_DEPT_CD = 'P1' and TransactionBranchGroup = 'Bermuda' and TRANSACTION_LINE_OF_BUSIN = 'GEN' then 'Gen Prop - Bermuda'
		                  when TXN_PROD_DEPT_CD = 'P1' and TransactionBranchGroup = 'Bermuda' and TRANSACTION_LINE_OF_BUSIN = 'ENER' then 'Energy'
		                  else 'Uncoded' end as Category
		            ,AcctPremUSD
		            ,AcctPremOrig
		        FROM EDW_PREPROD.dbo.v_treaty_unallocated_trxs
		        where AccountingPeriod <= @v_accounting_period
		        and TREATY_TYPE = 'NA Property XOL'
		        and ISNULL(REINSDESIGNATIONCODE1,'RD101') in ('RD101','RD102','RD103','RD105','RD106','RD107','RD108','RD109','RD110','RD111')
		        and ISNULL(DR_SUBPROGRAM,'Uncoded') not in ('First Nations','First Nations Habitational')
		        and not (TXN_PROD_DEPT_CD = 'P1' and TransactionBranchGroup = 'USA' and TXN_BRCH_CD = 'TORONTO' and ISNULL(BRKRGRP_NAME,'Uncoded') = 'Signature Risk')) attpols
			INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW att_plcy on att_plcy.PLCY_NBR = attpols.PLCY_NBR
			INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd on att_plcy.be_id = mpd.be_id
			INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW lob on attpols.TRANSACTION_LINE_OF_BUSIN = lob.TRANSACTION_LINE_OF_BUSIN and lob.END_DATE = '12/31/9999'
			INNER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH branch on attpols.TXN_BRCH_CD = branch.TXN_BRCH_CD and branch.END_DATE = '12/31/9999'
		group by attpols.TREATY_ID
		        ,attpols.TREATY_NAME
		        ,attpols.POLICY_SOURCE
		        ,attpols.PLCY_NBR
		        ,mpd.ASSRD_NAME
		        ,attpols.TransactionBranchGroup
		        ,attpols.TXN_BRCH_CD
		        ,branch.TXN_BRCH_NAME
		        ,attpols.BRKRGRP_NAME
		        ,attpols.policyeffdate
		        ,attpols.policyexpdate
		        ,attpols.TRANSACTION_LINE_OF_BUSIN
		        ,lob.TRANSACTION_LOB_NAME
		        ,attpols.DR_SUBPROGRAM
		        ,attpols.Category
		having sum(attpols.AcctPremOrig) <> 0

		SELECT elim.PLCY_NBR,
			   elim.TXN_BRCH_CD,
			   elim.TRANSACTION_LINE_OF_BUSIN,
			   sum(elim.FacPremUSD) as FacPremUSD,
			   sum(elim.FacPremOrig) as FacPremOrig,
			   sum(elim.MBTreatyPremUSD) as MBTreatyPremUSD,
			   sum(elim.MBTreatyPremOrig) as MBTreatyPremOrig
		into #tmp_elim_premium
		from (SELECT  MP_POL.PLCY_NBR ,
					  MAP_TRX_BRCH.TXN_BRCH_CD ,
					  MAP_TRANS_LOB.TRANSACTION_LINE_OF_BUSIN ,
					  MP_RI.plcy_type_name as CededPolicyType ,
					  case when MP_RI.plcy_type_name in ('Fac Proportional','FAC Non Proportional') then RS.CEDEDPREMIUMUSD else 0 end as FacPremUSD,
					  case when MP_RI.plcy_type_name in ('Fac Proportional','FAC Non Proportional') then RS.CEDEDPREMIUM else 0 end as FacPremOrig,
					  case when MP_RI.plcy_type_name = 'Treaty RI' then RS.CEDEDPREMIUMUSD else 0 end as MBTreatyPremUSD,
					  case when MP_RI.plcy_type_name = 'Treaty RI' then RS.CEDEDPREMIUM else 0 end as MBTreatyPremOrig
					  FROM    EDW_PREPROD.WHSUSR.RS_Direct_Underwriting RS
							  INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MP_POL ON RS.DIRECT_MSTR_PLCY_OID = MP_POL.BE_ID
							  INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI MP_RI ON RS.CEDED_MSTR_PLCY_OID = MP_RI.BE_ID
							  INNER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON RS.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE = '12/31/9999'
							  INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW MAP_TRANS_LOB ON RS.TRANSACTION_LOB_OID = MAP_TRANS_LOB.BE_ID AND MAP_TRANS_LOB.END_DATE ='12/31/9999'
					  where rs.accounting_period_date <= @vdtPeriodDate and 
      					(MP_RI.plcy_type_name in ('Fac Proportional','FAC Non Proportional') or (MP_RI.plcy_type_name = 'Treaty RI' and RS.TXN_PROD_DEPT_CD = 'C5' and ISNULL(RS.COVERAGE,'Uncoded') = 'MACHINE')) and
      					MP_POL.PLCY_NBR in (SELECT PLCY_NBR from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_SUBJECT_PREMIUM)) elim
		group by elim.PLCY_NBR,TXN_BRCH_CD,TRANSACTION_LINE_OF_BUSIN

		update sp
		set sp.FacPremUSD = elim.FacPremUSD,
			sp.FacPremOrig = elim.FacPremOrig,
			sp.MBTreatyPremUSD = elim.MBTreatyPremUSD,
			sp.MBTreatyPremOrig = elim.MBTreatyPremOrig
		from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_SUBJECT_PREMIUM sp
			INNER JOIN #tmp_elim_premium elim on 
				sp.plcy_nbr = elim.plcy_nbr and
				sp.TXN_BRCH_CD = elim.TXN_BRCH_CD and
				sp.TRANSACTION_LINE_OF_BUSIN = elim.TRANSACTION_LINE_OF_BUSIN

		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2
				   (TREATY_ID
				   ,TREATY_NAME
				   ,Category
				   ,NWSPUSD
				   ,NWSPOrig
				   ,AllocPct
				   ,DevelopedUSD
				   ,DevelopedOrig
				   ,AllocatedUSD
				   ,AllocatedOrig)

		SELECT TREATY_ID
			  ,TREATY_NAME
			  ,Category
			  ,sum(AcctPremUSD+FacPremUSD+MBTreatyPremUSD) as NWSPUSD
			  ,sum(AcctPremOrig+FacPremOrig+MBTreatyPremOrig) as NWSPOrig
			  ,0
			  ,0
			  ,0
			  ,0
			  ,0
		  FROM EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_SUBJECT_PREMIUM
		  where policyeffdate < '3/1/2019'
		  group by TREATY_ID,TREATY_NAME,Category

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2
		set AllocPct = 0.0878332
		where TREATY_ID = 177 and Category = 'Energy'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2
		set AllocPct = 0.0210768
		where TREATY_ID = 177 and Category = 'Gen Prop - Bermuda'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2
		set AllocPct = 0.0135677
		where TREATY_ID = 177 and Category = 'Gen Prop - US'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2
		set AllocPct = 0.0893988
		where TREATY_ID = 177 and Category = 'Inland Marine'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2
		set AllocPct = 0.0345513
		where TREATY_ID = 177 and Category = 'Programs'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2
		set AllocPct = 0.0453079
		where TREATY_ID = 189 and Category = 'Energy'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2
		set AllocPct = 0.0213578
		where TREATY_ID = 189 and Category = 'Gen Prop - Bermuda'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2
		set AllocPct = 0.0116031
		where TREATY_ID = 189 and Category = 'Gen Prop - US'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2
		set AllocPct = 0.1685010
		where TREATY_ID = 189 and Category = 'Inland Marine'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2
		set AllocPct = 0.0366303
		where TREATY_ID = 189 and Category = 'Programs'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2
		set DevelopedUSD = round(NWSPUSD*AllocPct,2),
		    DevelopedOrig = round(NWSPOrig*AllocPct,2)

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2
		set AllocatedUSD = round(DevelopedUSD*(round((select sum(NWSPUSD) from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2 x where x.TREATY_ID = 177)*.0364,2) /
		                                        (select sum(DevelopedUSD) from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2 y where y.TREATY_ID = 177)),2),
		    AllocatedOrig = round(DevelopedOrig*(round((select sum(NWSPOrig) from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2 x where x.TREATY_ID = 177)*.0364,2) /
		                                        (select sum(DevelopedOrig) from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2 y where y.TREATY_ID = 177)),2)
		where TREATY_ID = 177

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2
		set AllocatedUSD = round(DevelopedUSD*(round((select sum(NWSPUSD) from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2 x where x.TREATY_ID = 189)*.03005,2) /
		                                        (select sum(DevelopedUSD) from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2 y where y.TREATY_ID = 189)),2),
		    AllocatedOrig = round(DevelopedOrig*(round((select sum(NWSPOrig) from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2 x where x.TREATY_ID = 189)*.03005,2) /
		                                        (select sum(DevelopedOrig) from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2 y where y.TREATY_ID = 189)),2)
		where TREATY_ID = 189

		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3
				   (TREATY_ID
				   ,TREATY_NAME
				   ,Category
				   ,NWSPUSD
				   ,NWSPOrig
				   ,AllocPct
				   ,DevelopedUSD
				   ,DevelopedOrig
				   ,AllocatedUSD
				   ,AllocatedOrig)

		SELECT TREATY_ID
			  ,TREATY_NAME
			  ,Category
			  ,sum(AcctPremUSD+FacPremUSD+MBTreatyPremUSD) as NWSPUSD
			  ,sum(AcctPremOrig+FacPremOrig+MBTreatyPremOrig) as NWSPOrig
			  ,0
			  ,0
			  ,0
			  ,0
			  ,0
		  FROM EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_SUBJECT_PREMIUM
		  where TREATY_ID = 177 and not (Category = 'Energy' or (Category = 'Inland Marine' and DR_SUBPROGRAM = 'Wood Frame'))
		  group by TREATY_ID,TREATY_NAME,Category

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3
				   (TREATY_ID
				   ,TREATY_NAME
				   ,Category
				   ,NWSPUSD
				   ,NWSPOrig
				   ,AllocPct
				   ,DevelopedUSD
				   ,DevelopedOrig
				   ,AllocatedUSD
				   ,AllocatedOrig)

		SELECT TREATY_ID
			  ,TREATY_NAME
			  ,Category
			  ,sum(AcctPremUSD+FacPremUSD+MBTreatyPremUSD) as NWSPUSD
			  ,sum(AcctPremOrig+FacPremOrig+MBTreatyPremOrig) as NWSPOrig
			  ,0
			  ,0
			  ,0
			  ,0
			  ,0
		  FROM EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_SUBJECT_PREMIUM
		  where TREATY_ID = 189 and not (Category = 'Inland Marine' and DR_SUBPROGRAM = 'Wood Frame')
		  group by TREATY_ID,TREATY_NAME,Category

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3
		set AllocPct = 0.0175503
		where TREATY_ID = 177 and Category = 'Gen Prop - Bermuda'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3
		set AllocPct = 0.0120601
		where TREATY_ID = 177 and Category = 'Gen Prop - US'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3
		set AllocPct = 0.0652404
		where TREATY_ID = 177 and Category = 'Inland Marine'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3
		set AllocPct = 0.0225034
		where TREATY_ID = 177 and Category = 'Programs'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3
		set AllocPct = 0.0069024
		where TREATY_ID = 189 and Category = 'Energy'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3
		set AllocPct = 0.0181051
		where TREATY_ID = 189 and Category = 'Gen Prop - Bermuda'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3
		set AllocPct = 0.0105000
		where TREATY_ID = 189 and Category = 'Gen Prop - US'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3
		set AllocPct = 0.1147312
		where TREATY_ID = 189 and Category = 'Inland Marine'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3
		set AllocPct = 0.0170215
		where TREATY_ID = 189 and Category = 'Programs'

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3
		set DevelopedUSD = round(NWSPUSD*AllocPct,2),
		    DevelopedOrig = round(NWSPOrig*AllocPct,2)

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3
		set AllocatedUSD = round(DevelopedUSD*(round((select sum(NWSPUSD) from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3 x where x.TREATY_ID = 177)*.02076,2) /
		                                        (select sum(DevelopedUSD) from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3 y where y.TREATY_ID = 177)),2),
		    AllocatedOrig = round(DevelopedOrig*(round((select sum(NWSPOrig) from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3 x where x.TREATY_ID = 177)*.02076,2) /
		                                        (select sum(DevelopedOrig) from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3 y where y.TREATY_ID = 177)),2)
		where TREATY_ID = 177

		update EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3
		set AllocatedUSD = round(DevelopedUSD*(round((select sum(NWSPUSD) from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3 x where x.TREATY_ID = 189)*.01945,2) /
		                                        (select sum(DevelopedUSD) from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3 y where y.TREATY_ID = 189)),2),
		    AllocatedOrig = round(DevelopedOrig*(round((select sum(NWSPOrig) from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3 x where x.TREATY_ID = 189)*.01945,2) /
		                                        (select sum(DevelopedOrig) from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3 y where y.TREATY_ID = 189)),2)
		where TREATY_ID = 189

		update sp
		set sp.Layer2USDAllocPct = convert(decimal, sp.AcctPremUSD+sp.FacPremUSD+sp.MBTreatyPremUSD) / convert(decimal, cl2.NWSPUSD),
		    sp.Layer2OrigAllocPct = convert(decimal, sp.AcctPremOrig+sp.FacPremOrig+sp.MBTreatyPremOrig) / convert(decimal, cl2.NWSPOrig)
		from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_SUBJECT_PREMIUM sp
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2 cl2 on
				sp.TREATY_ID = cl2.TREATY_ID and sp.Category = cl2.Category
		where sp.policyeffdate < '3/1/2019'

		update sp
		set sp.Layer2PremUSD = round(sp.Layer2USDAllocPct * cl2.AllocatedUSD,2)
		from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_SUBJECT_PREMIUM sp
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2 cl2 on
				sp.TREATY_ID = cl2.TREATY_ID and sp.Category = cl2.Category
		where sp.policyeffdate < '3/1/2019'

		update sp
		set sp.Layer2PremOrig = case when sp.AcctPremUSD = sp.AcctPremOrig then sp.Layer2PremUSD else round((convert(decimal, sp.AcctPremOrig) / convert(decimal, sp.AcctPremUSD)) * sp.Layer2PremUSD,2) end
		from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_SUBJECT_PREMIUM sp
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER2 cl2 on
				sp.TREATY_ID = cl2.TREATY_ID and sp.Category = cl2.Category
		where sp.policyeffdate < '3/1/2019'

		update sp
		set sp.Layer3USDAllocPct = convert(decimal, sp.AcctPremUSD+sp.FacPremUSD+sp.MBTreatyPremUSD) / convert(decimal, cl3.NWSPUSD),
		    sp.Layer3OrigAllocPct = convert(decimal, sp.AcctPremOrig+sp.FacPremOrig+sp.MBTreatyPremOrig) / convert(decimal, cl3.NWSPOrig)
		from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_SUBJECT_PREMIUM sp
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3 cl3 on
				sp.TREATY_ID = cl3.TREATY_ID and sp.Category = cl3.Category
		where sp.TREATY_ID = 177 and not (sp.Category = 'Energy' or (sp.Category = 'Inland Marine' and sp.DR_SUBPROGRAM = 'Wood Frame'))

		update sp
		set sp.Layer3PremUSD = round(sp.Layer3USDAllocPct * cl3.AllocatedUSD,2)
		from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_SUBJECT_PREMIUM sp
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3 cl3 on
				sp.TREATY_ID = cl3.TREATY_ID and sp.Category = cl3.Category
		where sp.TREATY_ID = 177 and not (sp.Category = 'Energy' or (sp.Category = 'Inland Marine' and sp.DR_SUBPROGRAM = 'Wood Frame'))

		update sp
		set sp.Layer3PremOrig = case when sp.AcctPremUSD = sp.AcctPremOrig then sp.Layer3PremUSD else round((convert(decimal, sp.AcctPremOrig) / convert(decimal, sp.AcctPremUSD)) * sp.Layer3PremUSD,2) end
		from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_SUBJECT_PREMIUM sp
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3 cl3 on
				sp.TREATY_ID = cl3.TREATY_ID and sp.Category = cl3.Category
		where sp.TREATY_ID = 177 and not (sp.Category = 'Energy' or (sp.Category = 'Inland Marine' and sp.DR_SUBPROGRAM = 'Wood Frame'))

		update sp
		set sp.Layer3USDAllocPct = convert(decimal, sp.AcctPremUSD+sp.FacPremUSD+sp.MBTreatyPremUSD) / convert(decimal, cl3.NWSPUSD),
		    sp.Layer3OrigAllocPct = convert(decimal, sp.AcctPremOrig+sp.FacPremOrig+sp.MBTreatyPremOrig) / convert(decimal, cl3.NWSPOrig)
		from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_SUBJECT_PREMIUM sp
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3 cl3 on
				sp.TREATY_ID = cl3.TREATY_ID and sp.Category = cl3.Category
		where sp.TREATY_ID = 189 and not (sp.Category = 'Inland Marine' and sp.DR_SUBPROGRAM = 'Wood Frame')

		update sp
		set sp.Layer3PremUSD = round(sp.Layer3USDAllocPct * cl3.AllocatedUSD,2)
		from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_SUBJECT_PREMIUM sp
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3 cl3 on
				sp.TREATY_ID = cl3.TREATY_ID and sp.Category = cl3.Category
		where sp.TREATY_ID = 189 and not (sp.Category = 'Inland Marine' and sp.DR_SUBPROGRAM = 'Wood Frame')

		update sp
		set sp.Layer3PremOrig = case when sp.AcctPremUSD = sp.AcctPremOrig then sp.Layer3PremUSD else round((convert(decimal, sp.AcctPremOrig) / convert(decimal, sp.AcctPremUSD)) * sp.Layer3PremUSD,2) end
		from EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_SUBJECT_PREMIUM sp
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_CALCS_LAYER3 cl3 on
				sp.TREATY_ID = cl3.TREATY_ID and sp.Category = cl3.Category
		where sp.TREATY_ID = 189 and not (sp.Category = 'Inland Marine' and sp.DR_SUBPROGRAM = 'Wood Frame')

		INSERT INTO  EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_ALLOCATION
				   (AccountingPeriod
				   ,TREATY_ID
				   ,TREATY_NAME
				   ,POLICY_SOURCE
				   ,PLCY_NBR
				   ,ASSRD_NAME
				   ,TransactionBranchGroup
				   ,TXN_BRCH_CD
				   ,TXN_BRCH_NAME
				   ,BRKRGRP_NAME
				   ,policyeffdate
				   ,policyexpdate
				   ,TRANSACTION_LINE_OF_BUSIN
				   ,TRANSACTION_LOB_NAME
				   ,DR_SUBPROGRAM
				   ,Category
				   ,AcctPremUSD
				   ,AcctPremOrig
				   ,FacPremUSD
				   ,FacPremOrig
				   ,MBTreatyPremUSD
				   ,MBTreatyPremOrig
				   ,Layer2PremUSD
				   ,Layer2PremOrig
				   ,Layer3PremUSD
				   ,Layer3PremOrig)

		SELECT @v_accounting_period
			  ,TREATY_ID
			  ,TREATY_NAME
			  ,POLICY_SOURCE
			  ,PLCY_NBR
			  ,ASSRD_NAME
			  ,TransactionBranchGroup
			  ,TXN_BRCH_CD
			  ,TXN_BRCH_NAME
			  ,BRKRGRP_NAME
			  ,policyeffdate
			  ,policyexpdate
			  ,TRANSACTION_LINE_OF_BUSIN
			  ,TRANSACTION_LOB_NAME
			  ,DR_SUBPROGRAM
			  ,Category
			  ,AcctPremUSD
			  ,AcctPremOrig
			  ,FacPremUSD
			  ,FacPremOrig
			  ,MBTreatyPremUSD
			  ,MBTreatyPremOrig
			  ,Layer2PremUSD
			  ,Layer2PremOrig
			  ,Layer3PremUSD
			  ,Layer3PremOrig
		  FROM EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_SUBJECT_PREMIUM

		/******************************************************************************************************************
		Declare cursor to get the allocated premium needed to be inserted into EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
		*******************************************************************************************************************/

		DECLARE @TREATY_ID AS INT ,
		    @plcy_nbr AS VARCHAR(75) ,
		    @TXN_BRCH_CD AS VARCHAR(255) ,
		    @TRANSACTION_LINE_OF_BUSIN AS VARCHAR(255) ,
		    @v_Layer2PremUSD_cm money ,
		    @v_Layer2PremOrig_cm money ,
		    @v_Layer3PremUSD_cm money ,
		    @v_Layer3PremOrig_cm money ,
		    @v_Layer2PremUSD_lm money ,
		    @v_Layer2PremOrig_lm money ,
		    @v_Layer3PremUSD_lm money ,
		    @v_Layer3PremOrig_lm money ,
		    @AUDIT_NBR AS VARCHAR(255) ,
		    @STATSHEADERSEQ AS VARCHAR(255) ,
		    @StatsSecSeq AS VARCHAR(255) ,
		    @StatsAmtSeq AS VARCHAR(255) ,
		    @StatsPostingSeq AS VARCHAR(255) ,
		    @StatsLedgerSeq AS VARCHAR(255) ,
		    @DARWIN_TRX_ID as int ,
		    @COVERAGE as varchar(10) ,
		    @AcctPremUSD as money ,
		    @AcctPremOrig as money ,
		    @OriginalCurrencyCode AS VARCHAR(255) ,
		    @v_layer1_premium_usd money ,
		    @v_layer2_premium_usd money ,
		    @v_layer3_premium_usd money ,
		    @v_layer4_premium_usd money ,
		    @v_layer1_premium_orig money ,
		    @v_layer2_premium_orig money ,
		    @v_layer3_premium_orig money ,
		    @v_layer4_premium_orig money

		DECLARE reins_trx_alloc_cursor CURSOR
		FOR
			SELECT TREATY_ID,PLCY_NBR,TXN_BRCH_CD,TRANSACTION_LINE_OF_BUSIN
				  ,sum(Layer2PremUSD_cm) as Layer2PremUSD_cm
				  ,sum(Layer2PremOrig_cm) as Layer2PremOrig_cm
				  ,sum(Layer3PremUSD_cm) as Layer3PremUSD_cm
				  ,sum(Layer3PremOrig_cm) as Layer3PremOrig_cm
				  ,sum(Layer2PremUSD_lm) as Layer2PremUSD_lm
				  ,sum(Layer2PremOrig_lm) as Layer2PremOrig_lm
				  ,sum(Layer3PremUSD_lm) as Layer3PremUSD_lm
				  ,sum(Layer3PremOrig_lm) as Layer3PremOrig_lm from (
			SELECT TREATY_ID,PLCY_NBR,TXN_BRCH_CD,TRANSACTION_LINE_OF_BUSIN,
			       Layer2PremUSD as Layer2PremUSD_cm,Layer2PremOrig as Layer2PremOrig_cm,Layer3PremUSD as Layer3PremUSD_cm,Layer3PremOrig as Layer3PremOrig_cm,
			       0 as Layer2PremUSD_lm,0 as Layer2PremOrig_lm,0 as Layer3PremUSD_lm,0 as Layer3PremOrig_lm
			  FROM EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_ALLOCATION
			  where AccountingPeriod = @v_accounting_period
			UNION ALL
			SELECT TREATY_ID,PLCY_NBR,TXN_BRCH_CD,TRANSACTION_LINE_OF_BUSIN,
			       0 as Layer2PremUSD_cm,0 as Layer2PremOrig_cm,0 as Layer3PremUSD_cm,0 as Layer3PremOrig_cm,
			       Layer2PremUSD as Layer2PremUSD_lm,Layer2PremOrig as Layer2PremOrig_lm,Layer3PremUSD as Layer3PremUSD_lm,Layer3PremOrig as Layer3PremOrig_lm
			  FROM EDW_PREPROD.dbo.LOOKUP_TREATY_NAPROP_XOL_ALLOCATION
			  where AccountingPeriod = @v_accounting_period_lm) allocs
			group by TREATY_ID,PLCY_NBR,TXN_BRCH_CD,TRANSACTION_LINE_OF_BUSIN
			order by 1,2,3,4

		OPEN reins_trx_alloc_cursor

    ALLOCATEINSERTLOOP:

		FETCH NEXT FROM reins_trx_alloc_cursor INTO @TREATY_ID, @plcy_nbr, @TXN_BRCH_CD, @TRANSACTION_LINE_OF_BUSIN,
		                                            @v_Layer2PremUSD_cm, @v_Layer2PremOrig_cm, @v_Layer3PremUSD_cm, @v_Layer3PremOrig_cm,
		                                            @v_Layer2PremUSD_lm, @v_Layer2PremOrig_lm, @v_Layer3PremUSD_lm, @v_Layer3PremOrig_lm
                                         
		IF @@FETCH_STATUS <> 0 GOTO ALLOCATEINSERTFINISH 
        
		IF @v_Layer2PremUSD_cm  = @v_Layer2PremUSD_lm  and
		   @v_Layer2PremOrig_cm = @v_Layer2PremOrig_lm and
		   @v_Layer3PremUSD_cm = @v_Layer3PremUSD_lm and
		   @v_Layer3PremOrig_cm = @v_Layer3PremOrig_lm
			BEGIN
				GOTO ALLOCATEINSERTLOOP
			END
		
		SET @v_trx_being_processed = convert(varchar(40),@TREATY_ID) + '-' + @plcy_nbr + '-' + @TXN_BRCH_CD + '-' + @TRANSACTION_LINE_OF_BUSIN
        
		SET @DARWIN_TRX_ID = 0
		SET @COVERAGE = '*'
		SET @AcctPremUSD = 0
		SET @AcctPremOrig = 0

        select  top 1

			@AUDIT_NBR = rs.AUDIT_NBR,
			@STATSHEADERSEQ = rs.STATSHEADERSEQ,
			@StatsSecSeq = rs.StatsSecSeq,
			@StatsAmtSeq = rs.StatsAmtSeq,
			@StatsPostingSeq = rs.StatsPostingSeq,
			@StatsLedgerSeq = rs.StatsLedgerSeq,
			@DARWIN_TRX_ID = rs.darwin_trx_id,
			@COVERAGE = rs.coverage,
			@AcctPremUSD = rs.premiumusd,
			@AcctPremOrig = rs.premium,
			@OriginalCurrencyCode = MAP_ORIG_CURRENCY.ORIG_CURR_CD

        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
                INNER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Underwriting rs ON rs.DIRECT_MSTR_PLCY_OID = mpd.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MT_AP ON RS.ACCOUNTING_PERIOD_MONTH__ = MT_AP.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIG_CURRENCY ON RS.ORIG_ORIG_CURR_OID=MAP_ORIG_CURRENCY.BE_ID AND MAP_ORIG_CURRENCY.END_DATE ='12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON RS.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW MAP_TRANS_LOB ON RS.TRANSACTION_LOB_OID = MAP_TRANS_LOB.BE_ID AND MAP_TRANS_LOB.END_DATE ='12/31/9999'
        WHERE   mpd.PLCY_NBR = @plcy_nbr and rs.premiumusd <> 0 and 
		        MAP_TRX_BRCH.TXN_BRCH_CD = @TXN_BRCH_CD and MAP_TRANS_LOB.TRANSACTION_LINE_OF_BUSIN = @TRANSACTION_LINE_OF_BUSIN and
		        MT_AP.MONTH_CODE <= replace(@v_accounting_period,'/','M')
		order by rs.darwin_trx_id asc,rs.premiumusd desc

		if @AcctPremUSD = 0
		BEGIN
			SET @v_log_message = 'Unable to locate transaction to attach allocation'
			GOTO ALLOCATEWRITELOG
		END
		
		SET @v_layer1_premium_usd = 0
		SET @v_layer2_premium_usd = @v_Layer2PremUSD_cm - @v_Layer2PremUSD_lm
		SET @v_layer3_premium_usd = @v_Layer3PremUSD_cm - @v_Layer3PremUSD_lm
		SET @v_layer4_premium_usd = 0

		SET @v_layer1_premium_orig = 0
		SET @v_layer2_premium_orig = @v_Layer2PremOrig_cm - @v_Layer2PremOrig_lm
		SET @v_layer3_premium_orig = @v_Layer3PremOrig_cm - @v_Layer3PremOrig_lm
		SET @v_layer4_premium_orig = 0

		set @v_rows_processed = @v_rows_processed + 1

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_TREATY_ALLOCATED_PREMIUM
			(AUDIT_NBR,STATSHEADERSEQ,StatsSecSeq,StatsAmtSeq,StatsPostingSeq,StatsLedgerSeq,AccountingPeriod,treaty_id,
			 automated_yn,fac_indicator_yn,fac_prm_usd,transaction_prm_usd,layer1_prm_usd,layer2_prm_usd,layer3_prm_usd,layer4_prm_usd,
			 OriginalCurrencyCode,fac_prm_orig,transaction_prm_orig,layer1_prm_orig,layer2_prm_orig,layer3_prm_orig,layer4_prm_orig,insert_datetime)
			VALUES (@AUDIT_NBR,@STATSHEADERSEQ,@StatsSecSeq,@StatsAmtSeq,@StatsPostingSeq,@StatsLedgerSeq,@v_accounting_period,@TREATY_ID,
					'Y','N',0,0,@v_layer1_premium_usd,@v_layer2_premium_usd,@v_layer3_premium_usd,@v_layer4_premium_usd,
					@OriginalCurrencyCode,0,0,@v_layer1_premium_orig,@v_layer2_premium_orig,@v_layer3_premium_orig,
					@v_layer4_premium_orig,getdate()) 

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
				SET @v_user_message = 'All transations have allocated successfully for period: ' + @v_accounting_period
			END
		ELSE
			BEGIN
				SET @v_user_message = 'There are transactions that did not allocate successfully for period: ' + @v_accounting_period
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

