-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_populate_RS_TIRS_UNDERWRITING


CREATE PROCEDURE dbo.usp_populate_RS_TIRS_UNDERWRITING 
@FULL_LOAD bit = 0  -- false default value
AS 

	/*****************************************************************************
	**		Name:	schemaname.sproc_name
	**		Desc:	add description here
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2022-06-13	Max Hill		Add funds withheld - for intial run these have been set to update historic records but this should be reverted to only current month similar to all other measures
	**		2024-05-10	Ben Renshaw		Added InceptionFrom and InceptionTo to the dbo.solvency_II_regulatory_etl table to allow Solvency II mapping by inception date
	**
	**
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
		

		--DECLARE @FULL_LOAD bit = 1  -- false default value
		SELECT P2.accounting_period_date as reg_date, isnull(P1.accounting_period_close_date+1,'') Accounting_Start_Date, P2.accounting_period_close_date as Accounting_End_Date 
		into #accounting_periods FROM Insight.dbo.accounting_periods P2 left join
		Insight.dbo.accounting_periods P1 on P2.accounting_period_key =P1.accounting_period_key+1;
		DECLARE @CURRENT_REG_DATE DATETIME;

		SELECT @CURRENT_REG_DATE=   reg_date
		FROM  #accounting_periods P 
		where DATEADD(dd, DATEDIFF(dd, 0,getdate()), 0) between   
		DATEADD(dd, DATEDIFF(dd, 0,Accounting_Start_Date), 0)+1 and 	DATEADD(dd, DATEDIFF(dd, 0,Accounting_End_Date), 0)+1

		
		SELECT *  INTO #acct_doc FROM SRC_TIRS_DB.dbo.acct_doc
		CREATE clustered INDEX PIndex
		ON #acct_doc (doc_key);

		CREATE NONCLUSTERED  INDEX  PNCIndex
		ON #acct_doc (reg_dt);


		;WITH CTE 
		AS (
				SELECT 
						distinct  
						RTRIM(LTRIM(cast(ad.trty_no as varchar(5))))							COLLATE Latin1_General_CI_AI	as Treaty_NBR,
						RTRIM(LTRIM(cast (ad.und_yr as varchar(4))))							COLLATE Latin1_General_CI_AI	as UNDERWRITING_YEAR,
						RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI	as CONTRACT_NBR,
						RTRIM(LTRIM(CAST (ceded_tm.trty_no as char(5)) + cast (ceded_tm.und_yr as char(4))))COLLATE Latin1_General_CI_AI	as CEDED_CONTRACT_NBR, 
						RTRIM(LTRIM(ad.curr_cd))												COLLATE Latin1_General_CI_AI	as TIRS_ORIG_CURR_CD, 
						RTRIM(LTRIM(cn.curr_nm))												COLLATE Latin1_General_CI_AI	as TIRS_ORIG_CURR_NAME,
						RTRIM(LTRIM(lob.desc_txt))												COLLATE Latin1_General_CI_AI	as LOB_NAME,
						cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime)					as reg_date,
						RTRIM(LTRIM(AM.ASLOB))													COLLATE Latin1_General_CI_AI	AS ASLOB,
						--RTRIM(LTRIM(tm.clm_rpt_flg))											COLLATE Latin1_General_CI_AI	as CLMS_PROCSS_CLM_DEPT,
						--CASE ad.assumed_ceded_flg when 'C' then 'Ceded' when 'A' then 'Assumed' end COLLATE Latin1_General_CI_AI  as TIRS_UW_ASSM_CEDED_NAME,
						ad.assumed_ceded_flg													COLLATE Latin1_General_CI_AI	as assumed_ceded_flg,
						solII.solvency_II_regulatory_key
						FROM  				
						src_tirs_db.dbo.acct_byline ab
						inner join #acct_doc ad on ab.doc_key = ad.doc_key
						--left outer join SRC_TIRS_DB.dbo.xrf_doc_type DC on AD.doc_type_cd=DC.doc_type_cd
						left outer join SRC_TIRS_DB.dbo.trty_master tm on tm.trty_key = ad.trty_key
						left outer join SRC_TIRS_DB.dbo.trty_master ceded_tm on ceded_tm.trty_key = ad.Ceded_trty_key
						LEFT outer join SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = ab.pr_cls_cd
						LEFT outer join SRC_TIRS_DB.dbo.xrf_annl_stmt_line aslob on lob.annl_stmt_key = aslob.annl_stmt_key
						LEFT outer join SRC_TIRS_DB.dbo.xrf_curr_cds AS xt ON ad.curr_cd = xt.curr_cd AND cast(isnull(ad.reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime) = xt.xch_rt_dt
						LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_curr_names cn ON ad.curr_cd = cn.curr_cd
						LEFT OUTER JOIN EDW_STAGING.[dbo].[TIRS_ASLOBCodeMapping] AM  on AM.pro_xol_flg=TM.pro_xol_flg COLLATE Latin1_General_CI_AI   and AM.annl_stmt_ln=aslob.annl_stmt_ln COLLATE Latin1_General_CI_AI
						LEFT OUTER JOIN SRC_TIRS_DB.[dbo].[xrf_rpt_ofc] XR on XR.rpt_ofc_cd= TM.rpt_ofc_cd
						LEFT outer JOIN SRC_TIRS_DB.dbo.xrf_sub_dept_cds AS sd ON tm.sub_dept_key = sd.sub_dept_key
						LEFT OUTER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl solII on	solII.source='TIRS' and  solII.assumed_or_direct = 'Assumed'
						and isnull(solII.branch_name,'') collate Latin1_General_CI_AI =				isnull(XR.rpt_ofc_nm,'') 
						and isnull(solII.product_group_name,'')collate Latin1_General_CI_AI =		isnull(sd.division_nm,'') 
						and isnull(solII.product_department_name,'') collate Latin1_General_CI_AI =	isnull(sd.dept_nm,'') 
						and isnull(solII.sub_product,'')  collate Latin1_General_CI_AI=				isnull(Sd.sub_dept_nm,'') 
						and isnull(solII.lob_name,'')collate Latin1_General_CI_AI=					isnull(lob.desc_txt,'') 
						and isnull(solII.prorata_or_xol,'') collate Latin1_General_CI_AI=			isnull(case when TM.pro_xol_flg ='X' then 'XOL' else 'Pro Rata' END ,'')  
						and isnull(solII.treaty_or_fav,'') collate Latin1_General_CI_AI =			isnull(CASE WHEN TM.trty_or_fac_flg='F' then 'FAC' else 'Treaty' end ,'') 
						and isnull(solII.property_or_casualty,'') collate Latin1_General_CI_AI=  	isnull(case when sd.division_nm like '%property%' then 'PROPERTY' when sd.division_nm like '%marine%' then 'PROPERTY'  else 'CASUALTY' END,'')
						and isnull(solII.is_lloyds,'')collate Latin1_General_CI_AI= isnull(case when  XR.rpt_ofc_nm like '%lloyd%' then 'Lloyds' else 'Non-Lloyds' end,'')
						and isnull(solII.transaction_ASLOB_code,'')collate Latin1_General_CI_AI= isnull(aslob.annl_stmt_ln,'') 
						AND COALESCE(solII.InceptionFrom, tm.inception_dt, '1 Jan 1900') <= COALESCE(tm.inception_dt, '1 Jan 1900')
						AND COALESCE(solII.InceptionTo, tm.inception_dt, '1 Jan 1900') >= COALESCE(tm.inception_dt, '1 Jan 1900')
					where  ad.status_flg  = 'P'
					AND
					(
								 
										EXISTS  
										(
											SELECT 1 FROM 
											src_tirs_db.dbo.acct_byline ab2
											inner join #acct_doc ad2 on ab2.doc_key = ad2.doc_key
											where	  
												  (ab2.touch_dt > DATEADD(DAY,-7,GETDATE()) OR ad2.touch_dt > DATEADD(DAY,-7,GETDATE()) OR ad2.create_dt  > DATEADD(DAY,-7,GETDATE())  OR  AD2.reg_dt =@CURRENT_REG_DATE )
												  AND ad2.trty_no= ad.trty_no
												  AND ad2.und_yr=AD.und_yr	
										  )
										
								  OR 
									   EXISTS  (						   
										SELECT * FROM EDW_PREPROD..T_Code_History H 
										WHERE h.START_DATE > DATEADD(DAY,-45,GETDATE()) 
										AND RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI = H.Contract_NBR
										 ) -- get only contracts with L code changes in the last 45 days							

						OR
								@FULL_LOAD=1  -- load everything

					)
				
			)


		SELECT  cte.TREATY_NBR, cte.UNDERWRITING_YEAR , cte.CONTRACT_NBR, cte.CEDED_CONTRACT_NBR ,/* cte.contract_name,*/cte.TIRS_ORIG_CURR_CD, cte.TIRS_ORIG_CURR_NAME ,
		cte.lob_name,
		 aslob, /* CLMS_PROCSS_CLM_DEPT,*/assumed_ceded_flg,solvency_II_regulatory_key, reg_date --MissingSeqID as reg_date  
		into #base_key
		FROM CTE

		
		CREATE clustered INDEX PIndex
		ON #base_key (CONTRACT_NBR, assumed_ceded_flg,TIRS_ORIG_CURR_CD, LOB_NAME,reg_date);
		--OPTION (MAXRECURSION 0) ;
		 
		SELECT 
		RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI	as CONTRACT_NBR,
		RTRIM(LTRIM(CAST (ceded_tm.trty_no as char(5)) + cast (ceded_tm.und_yr as char(4))))COLLATE Latin1_General_CI_AI	as CEDED_CONTRACT_NBR, 
		RTRIM(LTRIM(ad.curr_cd))												COLLATE Latin1_General_CI_AI	as TIRS_ORIG_CURR_CD,
		RTRIM(LTRIM(lob.desc_txt))												COLLATE Latin1_General_CI_AI	as LOB_NAME ,
		cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime)					as reg_date,
		isnull(unearned_prem,0)																					as uepr,
		isnull(dac_assets,0)																					as dac,
		cast (acct_to_dt as datetime)																			as acct_to_dt,
		ad.assumed_ceded_flg													COLLATE Latin1_General_CI_AI	as assumed_ceded_flg
		into #UEPR_PREP
		FROM  				
		src_tirs_db.dbo.acct_byline ab
		inner join #acct_doc ad on ab.doc_key = ad.doc_key
		left outer join SRC_TIRS_DB.dbo.trty_master ceded_tm on ceded_tm.trty_key = ad.Ceded_trty_key
		left outer join SRC_TIRS_DB.dbo.xrf_doc_type DC on AD.doc_type_cd=DC.doc_type_cd
		LEFT outer join SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = ab.pr_cls_cd
		WHERE RTRIM(LTRIM(DC.desc_txt)) in ('Unearned Prem Auto Calc','Adjustment','Reported','Deposit','Cancellation' ,'Correction')
		and ad.status_flg  = 'P'
		AND EXISTS (SELECT 1 FROM #base_key BK WHERE BK.CONTRACT_NBR=RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI)
		

		CREATE clustered INDEX PIndex
		ON #UEPR_PREP (CONTRACT_NBR, TIRS_ORIG_CURR_CD,LOB_NAME,assumed_ceded_flg,CEDED_CONTRACT_NBR,acct_to_dt,reg_date);



		--;WITH UEPR_PREP2 AS(
			SELECT  BK.CONTRACT_NBR, BK.assumed_ceded_flg, BK.TIRS_ORIG_CURR_CD,BK.LOB_NAME, BK.reg_date, p2.reg_date AS det_reg_date,-- p2.acct_to_dt, 
			ISNULL( p2.uepr,0) AS uepr , ISNULL(p2.dac,0) AS DAC,
				/* 
					-- obtain the dense_rank for all the unique acct_to_dt's
					-- obtain the row count for all the reg dates within the dense_rank
					*/
			ROW_NUMBER() OVER(PARTITION BY BK.CONTRACT_NBR,BK.assumed_ceded_flg,BK.TIRS_ORIG_CURR_CD,BK.lob_name, p2.acct_to_dt,BK.reg_Date ORDER BY p2.reg_date) AS Row,
			DENSE_RANK() OVER(PARTITION BY BK.CONTRACT_NBR,BK.assumed_ceded_flg,BK.TIRS_ORIG_CURR_CD,BK.lob_name, BK.reg_date ORDER BY p2.acct_to_dt)  AS dense_Rank
			into #UEPR_PREP2
			 FROM #base_key BK 
			 OUTER APPLY ( 
					SELECT  CONTRACT_NBR,assumed_ceded_flg,TIRS_ORIG_CURR_CD,LOB_NAME, A.reg_date, A.acct_to_dt, SUM(uepr) AS UEPR, SUM(DAC) AS DAC
					FROM (
						 SELECT *,
						 RANK() OVER(PARTITION BY CONTRACT_NBR,assumed_ceded_flg,TIRS_ORIG_CURR_CD,lob_name, p2.reg_date ORDER BY p2.acct_to_dt DESC ) r1 
						  FROM #UEPR_PREP	P2	 
						 WHERE   BK.CONTRACT_NBR=p2.CONTRACT_NBR
								AND BK.assumed_ceded_flg=p2.assumed_ceded_flg
								AND BK.TIRS_ORIG_CURR_CD=p2.TIRS_ORIG_CURR_CD
								AND BK.LOB_NAME=p2.LOB_NAME
								AND BK.reg_date >= P2.reg_date
						) A WHERE r1=1
					GROUP BY CONTRACT_NBR,assumed_ceded_flg,TIRS_ORIG_CURR_CD,LOB_NAME, reg_date,acct_to_dt
			)p2
		--)

		CREATE clustered INDEX PIndex
		ON #UEPR_PREP2 (CONTRACT_NBR, TIRS_ORIG_CURR_CD,LOB_NAME,reg_date,assumed_ceded_flg, dense_rank);

		/*
		Re orders the dense rank for the accounting to period based on the reg dates.  This fixes an issue that is caused when an the accounting to dates are in the same same chronological order as the reg dates 
		example: contract-  115732009
		*/
		--, UEPR_PREP3 as (
		SELECT A.CONTRACT_NBR, A.assumed_ceded_flg, A.TIRS_ORIG_CURR_CD,A.LOB_NAME, A.reg_date, A.det_reg_date,A.uepr,A.DAC,A.row,
		 dense_Rank() OVER(PARTITION BY  A.CONTRACT_NBR,A.assumed_ceded_flg, A.TIRS_ORIG_CURR_CD,A.LOB_NAME, A.reg_date ORDER BY B.det_reg_date) as dense_rank 
		into #UEPR_PREP3
		FROM #UEPR_PREP2 as A left join #UEPR_PREP2 as B on  A.CONTRACT_NBR=B.CONTRACT_NBR and A.TIRS_ORIG_CURR_CD=B.TIRS_ORIG_CURR_CD and A.LOB_NAME=B.LOB_NAME

		 and A.reg_date=B.reg_date and A.assumed_ceded_flg=B.assumed_ceded_flg and A.dense_Rank=B.dense_Rank
		where B.Row=1
	--	) 

		-- Get the SUM of the UEPR for each CONTRACT_NBR and TIRS_ORIG_CURR_CD.  This is used below to subtract the sum of the UEPR for the prior acounting period.
		--,SUM_DR as (
			SELECT isnull(SUM(uepr),0) as UEPR,isnull(SUM(dac),0) as DAC,
			 CONTRACT_NBR, assumed_ceded_flg,TIRS_ORIG_CURR_CD,LOB_NAME, reg_date, dense_Rank
			 INTO #SUM_DR
			  FROM #UEPR_PREP3 
			group by CONTRACT_NBR,assumed_ceded_flg, TIRS_ORIG_CURR_CD,lob_name,reg_date ,dense_Rank
		--)


		CREATE clustered INDEX PIndex
		ON #SUM_DR (CONTRACT_NBR,assumed_ceded_flg, TIRS_ORIG_CURR_CD,lob_name,reg_date ,dense_Rank);


		;with UEPR_SUMMABLE as(

			SELECT
			E.CONTRACT_NBR,E.assumed_ceded_flg, E.TIRS_ORIG_CURR_CD,E.LOB_NAME, E.reg_date,-- det_reg_date,
		--	E.row, 
		--	E.uepr,
		--	E.dense_Rank,
		--	SUM_DR.dense_Rank,
		--	SUM_DR.UEPR
			  MAX(CASE WHEN E.REG_DATE =  det_reg_date then 
				case when E.dense_Rank > 1 and E.Row =1 then E.uepr - (isnull(SUM_DR.UEPR,0) ) ELSE E.uepr END
			  else NULL END)	 as SUMMABLE_UEPR,
			  MAX(CASE WHEN E.REG_DATE =  det_reg_date then 
				case when E.dense_Rank > 1 and E.Row =1 then E.dac - (isnull(SUM_DR.DAC,0) ) ELSE E.dac END 
			  else NULL END)	as SUMMABLE_DAC,
			  SUM(case when E.dense_Rank > 1 and E.Row =1 then E.uepr - (isnull(SUM_DR.UEPR,0) ) ELSE E.uepr END) as Running_Total_UEPR,
			  SUM(case when E.dense_Rank > 1 and E.Row =1 then E.dac - (isnull(SUM_DR.DAC,0) ) ELSE E.dac END)  as Running_Total_DAC 
			 FROM #UEPR_PREP3 E 
			 left join #SUM_DR as SUM_DR on SUM_DR.CONTRACT_NBR=E.CONTRACT_NBR -- Join back on the SUM Of the last accounting period
			 and SUM_DR.assumed_ceded_flg=E.assumed_ceded_flg
			 and SUM_DR.TIRS_ORIG_CURR_CD=E.TIRS_ORIG_CURR_CD
			 and SUM_DR.LOB_NAME=E.LOB_NAME
			 and SUM_DR.reg_date= E.reg_date
			and SUM_DR.dense_Rank=E.dense_Rank-1
		group by E.CONTRACT_NBR,E.assumed_ceded_flg, E.TIRS_ORIG_CURR_CD,E.LOB_NAME, E.reg_date
		)



		, DOC_TYPE_Montly_WP as (
			SELECT *
			from  (
						SELECT		
						RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI	as CONTRACT_NBR,
						ad.assumed_ceded_flg													COLLATE Latin1_General_CI_AI	as assumed_ceded_flg,
						RTRIM(LTRIM(ad.curr_cd))												COLLATE Latin1_General_CI_AI	as TIRS_ORIG_CURR_CD,
						RTRIM(LTRIM(lob.desc_txt))												COLLATE Latin1_General_CI_AI	as LOB_NAME ,
						cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime)					as reg_date,
						RTRIM(LTRIM(DC.desc_txt))												COLLATE Latin1_General_CI_AI	as doc_Type,
						isnull(ab.prem_wr,0)																					as WRTN_PREM
						FROM  				
						src_tirs_db.dbo.acct_byline ab
						inner join #acct_doc ad on ab.doc_key = ad.doc_key
						left outer join SRC_TIRS_DB.dbo.xrf_doc_type DC on AD.doc_type_cd=DC.doc_type_cd
						LEFT outer join SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = ab.pr_cls_cd
						WHERE RTRIM(LTRIM(DC.desc_txt)) <>'Unearned Prem Auto Calc'
						and ad.status_flg  = 'P'
						AND EXISTS (SELECT 1 FROM #base_key BK WHERE BK.CONTRACT_NBR=RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI)

				 )	 as B
 				pivot (SUM (WRTN_PREM) for doc_Type in 
 					(
 						[Swing Rate Adjustment]
						,[No Claims Rebate]
						,[Gross-Up]
						,[Premium Adjustment]
						,[Deposit]
						,[Portfolio]
						,[Correction]
						,[Reported]
						,[Accrual]
						,[Cancellation]  
						,[Reinstatement Premium]
						,[Adjustment]
 					)
 				) as SUM_DOCTYPE 
		)



		,DOC_TYPE_Montly_WP_USD as (
			SELECT *
			from  (
						SELECT		
						RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI	as CONTRACT_NBR,
						ad.assumed_ceded_flg													COLLATE Latin1_General_CI_AI	as assumed_ceded_flg,
						RTRIM(LTRIM(ad.curr_cd))												COLLATE Latin1_General_CI_AI	as TIRS_ORIG_CURR_CD,
						RTRIM(LTRIM(lob.desc_txt))												COLLATE Latin1_General_CI_AI	as LOB_NAME ,
						cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime)					as reg_date,
						RTRIM(LTRIM(DC.desc_txt))												COLLATE Latin1_General_CI_AI	as doc_Type,
						isnull(ab.prem_wr * xt.xch_rt,0)																		as WRTN_PREM_USD
						FROM  				
						src_tirs_db.dbo.acct_byline ab
						inner join #acct_doc ad on ab.doc_key = ad.doc_key
						left outer join SRC_TIRS_DB.dbo.xrf_doc_type DC on AD.doc_type_cd=DC.doc_type_cd
						LEFT outer join SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = ab.pr_cls_cd
						LEFT outer join SRC_TIRS_DB.dbo.xrf_curr_cds AS xt ON ad.curr_cd = xt.curr_cd AND cast(isnull(ad.reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime) = xt.xch_rt_dt
						WHERE RTRIM(LTRIM(DC.desc_txt)) <>'Unearned Prem Auto Calc'
						and  ad.status_flg  = 'P'
						AND EXISTS (SELECT 1 FROM #base_key BK WHERE BK.CONTRACT_NBR=RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI)

				 )	 as B
 				pivot (SUM (WRTN_PREM_USD) for doc_Type in 
 					(
 						[Swing Rate Adjustment]
						,[No Claims Rebate]
						,[Gross-Up]
						,[Premium Adjustment]
						,[Deposit]
						,[Portfolio]
						,[Correction]
						,[Reported]
						,[Accrual]
						,[Cancellation]  
						,[Reinstatement Premium]
						,[Adjustment]
 					)
 				) as SUM_DOCTYPE 
		)


		,Monthly_WP_Prep as (
			SELECT		
			RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI	as CONTRACT_NBR,
			ad.assumed_ceded_flg													COLLATE Latin1_General_CI_AI	as assumed_ceded_flg,
			RTRIM(LTRIM(ad.curr_cd))												COLLATE Latin1_General_CI_AI	as TIRS_ORIG_CURR_CD,
			RTRIM(LTRIM(lob.desc_txt))												COLLATE Latin1_General_CI_AI	as LOB_NAME ,
			cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime)					as reg_date,
			SUM(isnull(ab.prem_wr,0))																				as SUMMABLE_WRTN_PREM,
			SUM(isnull(ab.prem_wr * xt.xch_rt,0))																	as SUMMABLE_WRTN_PREM_USD,

			SUM(isnull(AB.Brokerage,0))																				as SUMMABLE_Brokerage,
			SUM(isnull(AB.Brokerage* xt.xch_rt,0))																	as SUMMABLE_Brokerage_USD,

			SUM(isnull(AB.Comm,0))																					as SUMMABLE_Commission,
			SUM(isnull(AB.Comm* xt.xch_rt,0))																		as SUMMABLE_Commission_USD,																	

			SUM(isnull(AB.tax_nonrefund,0))																			as SUMMABLE_tax_nonrefund,
			SUM(isnull(AB.tax_nonrefund* xt.xch_rt,0))																as SUMMABLE_tax_nonrefund_USD,

			SUM(isnull(AB.tax_on_prem,0))																			as SUMMABLE_tax_on_prem,
			SUM(isnull(AB.tax_on_prem* xt.xch_rt,0))																as SUMMABLE_tax_on_prem_USD,

			SUM(isnull(AB.Tax_refund,0))																			as SUMMABLE_Tax_refund,
			SUM(isnull(AB.Tax_refund* xt.xch_rt,0))																	as SUMMABLE_Tax_refund_USD,
				
			SUM(isnull(AB.pft_comm_pd,0))																			as Summable_Profit_Commission_Paid,
			SUM(isnull(AB.pft_comm_pd* xt.xch_rt,0))																as Summable_Profit_Commission_Paid_USD,

			SUM(isnull(AB.sldg_comm_amt,0))																			as Summable_Sliding_Scale_Commission,
			SUM(isnull(AB.sldg_comm_amt* xt.xch_rt,0))																as Summable_Sliding_Scale_Commission_USD,

			SUM(isnull(AB.overrider_comm_amt,0))																	as Summable_Overrider_Commission,
			SUM(isnull(AB.overrider_comm_amt* xt.xch_rt,0))															as Summable_Overrider_Commission_USD,

			SUM(isnull(AB.prov_comm_amt,0))																			as Summable_Provisional_Commission,
			SUM(isnull(AB.prov_comm_amt* xt.xch_rt,0))																as Summable_Provisional_Commission_USD,

			SUM(isnull(AB.deferred_comm_amt,0))																		as Summable_Deferred_Commission,
			SUM(isnull(AB.deferred_comm_amt* xt.xch_rt,0))															as Summable_Deferred_Commission_USD,

			SUM(isnull(AB. int_funds_wth,0))																		as SUMMABLE_int_funds_wth,
			SUM(isnull(AB. int_funds_wth* xt.xch_rt,0))																as SUMMABLE_int_funds_wth_USD,
				
			SUM(isnull(AB.int_funds_gross,0))																		as SUMMABLE_int_funds_gross,
			SUM(isnull(AB.int_funds_gross* xt.xch_rt,0))															as SUMMABLE_int_funds_gross_USD,

			SUM(isnull(AB.fire_prevent_fund,0))																		as SUMMABLE_fire_prevent_fund,
			SUM(isnull(AB.fire_prevent_fund* xt.xch_rt,0))															as SUMMABLE_fire_prevent_fund_USD,
			
			SUM(isnull(AB.xch_diff,0))																				as SUMMABLE_xch_diff,
			SUM(isnull(AB.xch_diff* xt.xch_rt,0))																	as SUMMABLE_xch_diff_USD,

			SUM(isnull(no_clm_rebate,0)	)																			as SUMMABLE_NO_CLM_RBT,
			SUM(isnull(no_clm_rebate * xt.xch_rt,0))																as SUMMABLE_NO_CLM_RBT_USD,

			SUM(isnull(AB.funds_wth_prem,0))																		as SUMMABLE_funds_withheld_premium,
			SUM(isnull(AB.funds_wth_prem* xt.xch_rt,0))																as SUMMABLE_funds_withheld_premium_USD,

			SUM(isnull(-AB.funds_rel_prem,0))																		as SUMMABLE_funds_released_premium,
			SUM(isnull(-AB.funds_rel_prem* xt.xch_rt,0))															as SUMMABLE_funds_released_premium_USD,
			
			SUM(isnull(AB.funds_wth_loss,0))																		as SUMMABLE_funds_withheld_losses,
			SUM(isnull(AB.funds_wth_loss* xt.xch_rt,0))																as SUMMABLE_funds_withheld_losses_USD,

--			SUM(isnull(-AB.funds_rel_loss,0))																		as SUMMABLE_funds_released_losses,
--			SUM(isnull(-AB.funds_rel_loss* xt.xch_rt,0))															as SUMMABLE_funds_released_losses_USD,

			SUM(isnull(AB.def_prem_wth,0))																			as SUMMABLE_deferred_withheld,
			SUM(isnull(AB.def_prem_wth* xt.xch_rt,0))																as SUMMABLE_deferred_withheld_USD,

			SUM(isnull(-AB.def_prem_rel,0))																			as SUMMABLE_deferred_released,
			SUM(isnull(-AB.def_prem_rel* xt.xch_rt,0))																as SUMMABLE_deferred_released_USD

			FROM  				
			src_tirs_db.dbo.acct_byline ab
			inner join #acct_doc ad on ab.doc_key = ad.doc_key
			left outer join SRC_TIRS_DB.dbo.xrf_doc_type DC on AD.doc_type_cd=DC.doc_type_cd
			LEFT outer join SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = ab.pr_cls_cd
			LEFT outer join SRC_TIRS_DB.dbo.xrf_curr_cds AS xt ON ad.curr_cd = xt.curr_cd AND cast(isnull(ad.reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime) = xt.xch_rt_dt
			where ad.status_flg  = 'P'
			AND EXISTS (SELECT 1 FROM #base_key BK WHERE BK.CONTRACT_NBR=RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI)
			group by RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4)))),ad.assumed_ceded_flg,RTRIM(LTRIM(ad.curr_cd)),RTRIM(LTRIM(lob.desc_txt)),RTRIM(LTRIM(cast (ad.und_yr as varchar(4)))), cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime)
			
		)


		,Monthly_WP as (
			SELECT B.*,
			DMW.[No Claims Rebate]			as 	[SUMMABLE_WRTN_PREM_No_Claims_Rebate],
			DMWU.[No Claims Rebate]			as 	[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD],
			DMW.[Reinstatement Premium]		as 	[SUMMABLE_WRTN_PREM_Reinstatement_Premium],
			DMWU.[Reinstatement Premium]	as 	[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD]
			 FROM Monthly_WP_Prep B
			left join DOC_TYPE_Montly_WP as DMW on DMW.CONTRACT_NBR=B.CONTRACT_NBR       and DMW.TIRS_ORIG_CURR_CD=B.TIRS_ORIG_CURR_CD and DMW.LOB_NAME=B.LOB_NAME   AND DMW.reg_date=B.reg_date and DMW.assumed_ceded_flg=B.assumed_ceded_flg
			left join DOC_TYPE_Montly_WP_USD as DMWU on DMWU.CONTRACT_NBR=B.CONTRACT_NBR and DMWU.TIRS_ORIG_CURR_CD=B.TIRS_ORIG_CURR_CD and DMWU.LOB_NAME=B.LOB_NAME and DMWU.reg_date=B.reg_date and DMWU.assumed_ceded_flg=B.assumed_ceded_flg
		)



		select BK.*,
		 US.SUMMABLE_UEPR, US.SUMMABLE_DAC,US.Running_Total_UEPR ,US.Running_Total_DAC, MP.SUMMABLE_WRTN_PREM, MP.SUMMABLE_WRTN_PREM_USD,  MP.[SUMMABLE_WRTN_PREM_No_Claims_Rebate], MP.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD], MP.[SUMMABLE_WRTN_PREM_Reinstatement_Premium], MP.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD], 
		 SUMMABLE_Brokerage,SUMMABLE_Brokerage_USD,SUMMABLE_Commission,SUMMABLE_Commission_USD,SUMMABLE_tax_nonrefund,SUMMABLE_tax_nonrefund_USD,SUMMABLE_tax_on_prem,SUMMABLE_tax_on_prem_USD,SUMMABLE_Tax_refund,SUMMABLE_Tax_refund_USD,
		 Summable_Profit_Commission_Paid,	Summable_Profit_Commission_Paid_USD,
		 Summable_Sliding_Scale_Commission, Summable_Sliding_Scale_Commission_USD,
		 Summable_Overrider_Commission,		Summable_Overrider_Commission_USD,
		 Summable_Provisional_Commission,	Summable_Provisional_Commission_USD,
		 Summable_Deferred_Commission,		Summable_Deferred_Commission_USD,
		 SUMMABLE_int_funds_gross,			SUMMABLE_int_funds_gross_USD,
		 SUMMABLE_int_funds_wth,			SUMMABLE_int_funds_wth_USD,
		 SUMMABLE_fire_prevent_fund,		SUMMABLE_fire_prevent_fund_USD,
		 SUMMABLE_xch_diff,					SUMMABLE_xch_diff_USD,
		 SUMMABLE_NO_CLM_RBT,				SUMMABLE_NO_CLM_RBT_USD,
		 SUMMABLE_funds_withheld_premium,	SUMMABLE_funds_withheld_premium_USD,
		 SUMMABLE_funds_released_premium,	SUMMABLE_funds_released_premium_USD,
		 SUMMABLE_funds_withheld_losses,	SUMMABLE_funds_withheld_losses_USD,
		 --SUMMABLE_funds_released_losses,	SUMMABLE_funds_released_losses_USD,
		 SUMMABLE_deferred_withheld,		SUMMABLE_deferred_withheld_USD,
		 SUMMABLE_deferred_released,		SUMMABLE_deferred_released_USD,
		--ROW_NUMBER() OVER(PARTITION BY BK.CONTRACT_NBR,BK.assumed_ceded_flg, BK.TIRS_ORIG_CURR_CD,BK.LOB_NAME  ORDER BY US.reg_date ) AS Row,  -- row num for calculating UEPR, this must include LOB 
		RANK() OVER(PARTITION BY BK.CONTRACT_NBR,BK.assumed_ceded_flg,BK.TIRS_ORIG_CURR_CD ORDER BY BK.reg_date ) as Row_Rate
		into #A2
		from #base_Key BK 
		LEFT JOIN UEPR_SUMMABLE US on BK.CONTRACT_NBR=US.CONTRACT_NBR and Bk.assumed_ceded_flg=US.assumed_ceded_flg and BK.LOB_NAME=US.LOB_NAME  and BK.TIRS_ORIG_CURR_CD=US.TIRS_ORIG_CURR_CD and BK.reg_date=US.reg_date
		LEFT JOIN Monthly_WP MP on BK.CONTRACT_NBR=MP.CONTRACT_NBR and Bk.assumed_ceded_flg=MP.assumed_ceded_flg and BK.LOB_NAME=MP.LOB_NAME   and BK.TIRS_ORIG_CURR_CD=MP.TIRS_ORIG_CURR_CD and BK.reg_date=MP.reg_date
	

		CREATE clustered INDEX PIndex
		ON #A2 (CONTRACT_NBR,assumed_ceded_flg, TIRS_ORIG_CURR_CD,LOB_NAME)

		SELECT * INTO #LGC FROM  EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES

		CREATE clustered INDEX PIndex
		ON #LGC (ISOCode,JoinMonth)

		;WITH  TIRS_ACCONTING_PERIOD_T2_Code as
		(
			SELECT H.contract_NBR,H.lob_name --EFFECTIVE PRIMARY KEY -- all fields below can change
			,COALESCE(AME.ActuarialLob,am.ActuarialLob) AS ActuarialLob, H.RPT_OFF_NAME, CLMS_PROCSS_CLM_DEPT,ICP_CEDED_FLG, TIM.[InsurerCode],  T2_code, H.T7_CODE, [T8_CODE],[T9_CODE], P.Reg_Date
			,[MBU],[L01],[L02],[L03],[L06],[l07],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD]
			  FROM  #accounting_periods P 
			inner join edw_preprod.dbo.T_Code_history H on DATEADD(DAY,1,P.Accounting_End_Date) > H.START_DATE and DATEADD(DAY,1,P.Accounting_End_Date) < H.end_date
			left join edw_staging..[TIRS_InsurerCodeMapping] TIM on H.RPT_OFF_NAME= TIM.[rpt_ofc_nm]
			LEFT JOIN EDW_Staging..TIRS_ActuarialLobMapping AM ON AM.rpt_ofc_nm=H.RPT_OFF_NAME AND AM.division_nm=H.DIV_NAME AND AM.dept_nm=H.DEPT_NAME AND AM.sub_dept_nm=H.SUB_DEPT_NAME AND AM.UNDERWRITING_YEAR=RIGHT(RTRIM(h.Contract_NBR),4) COLLATE DATABASE_DEFAULT
			LEFT JOIN EDW_Staging..TIRS_ActuarialLobMapping_Exceptions AME ON AME.CONTRACT_NBR=H.Contract_NBR 
			WHERE P.reg_date < DATEADD(MONTH,1,GETDATE())
		)



		--, underwriting_load as (
		SELECT 
		B.TREATY_NBR, B.UNDERWRITING_YEAR , B.ceded_contract_NBR,  cast(B.CONTRACT_NBR as varchar (25)) as CONTRACT_NBR,	B.TIRS_ORIG_CURR_CD, B.TIRS_ORIG_CURR_NAME ,B.lob_name, B.reg_date,
		B.solvency_II_regulatory_key,
		aslob --, CLMS_PROCSS_CLM_DEPT
		, CASE assumed_ceded_flg when 'C' then 'Ceded' when 'A' then 'Assumed' end  as TIRS_UW_ASSM_CEDED_NAME,
		
		 isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else Running_Total_UEPR END,0)  AS Running_Total_UEPR ,
		 isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else Running_Total_DAC END,0)   AS Running_Total_DAC ,

		--CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else Running_Total_WRTN_PREM_USD END,0) as MONEY )  AS Running_Total_WRTN_PREM_USD ,
		--CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else Running_Total_WRTN_PREM END,0) as MONEY )  AS Running_Total_WRTN_PREM ,
		SUMMABLE_WRTN_PREM,
		SUMMABLE_WRTN_PREM_USD,
		(isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else SUMMABLE_WRTN_PREM END,0)  )  AS SUMMABLE_WRTN_PREM_ALL_DOC_TYPES ,
		(isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else SUMMABLE_WRTN_PREM_USD END,0) ) AS SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD ,


		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else [SUMMABLE_WRTN_PREM_No_Claims_Rebate] END,0)  as MONEY ) AS [SUMMABLE_WRTN_PREM_No_Claims_Rebate] ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else [SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD] END,0)  as MONEY ) AS [SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD] ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else [SUMMABLE_WRTN_PREM_Reinstatement_Premium] END,0)  as MONEY ) AS [SUMMABLE_WRTN_PREM_Reinstatement_Premium] ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else [SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD] END,0) as MONEY )  AS [SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD] ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else SUMMABLE_UEPR END,0)  as MONEY ) AS SUMMABLE_UEPR ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else SUMMABLE_DAC END,0)  as MONEY ) AS SUMMABLE_DAC ,

		CAST ($0  as MONEY ) as SUMMABLE_UEPR_USD,
		CAST ($0  as MONEY ) as SUMMABLE_UEPR_RPT_CURR1,
		CAST ($0  as MONEY ) as SUMMABLE_UEPR_RPT_CURR2,
		CAST ($0  as MONEY ) as SUMMABLE_DAC_USD,
		CAST ($0  as MONEY ) as SUMMABLE_DAC_RPT_CURR1,
		CAST ($0  as MONEY ) as SUMMABLE_DAC_RPT_CURR2,
					
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_Brokerage END,0)  as MONEY ) as SUMMABLE_Brokerage,		
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_Brokerage_USD END,0)  as MONEY ) as SUMMABLE_Brokerage_USD,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_Commission END,0)  as MONEY ) as SUMMABLE_Commission,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_Commission_USD END,0)  as MONEY ) as SUMMABLE_Commission_USD,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_tax_nonrefund END,0)  as MONEY ) as SUMMABLE_tax_nonrefund,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_tax_nonrefund_USD END,0)  as MONEY ) as SUMMABLE_tax_nonrefund_USD,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_tax_on_prem END,0)  as MONEY ) as SUMMABLE_tax_on_prem,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_tax_on_prem_USD END,0)  as MONEY ) as SUMMABLE_tax_on_prem_USD,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_Tax_refund END,0)  as MONEY ) as SUMMABLE_Tax_refund,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_Tax_refund_USD END,0)  as MONEY ) as SUMMABLE_Tax_refund_USD,


		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else Summable_Profit_Commission_Paid END,0)  as MONEY ) as Summable_Profit_Commission_Paid,		
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else Summable_Profit_Commission_Paid_USD END,0)  as MONEY ) as Summable_Profit_Commission_Paid_USD,

		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else Summable_Sliding_Scale_Commission END,0)  as MONEY ) as Summable_Sliding_Scale_Commission,		
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else Summable_Sliding_Scale_Commission_USD END,0)  as MONEY ) as Summable_Sliding_Scale_Commission_USD,

		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else Summable_Overrider_Commission END,0)  as MONEY ) as Summable_Overrider_Commission,		
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else Summable_Overrider_Commission_USD END,0)  as MONEY ) as Summable_Overrider_Commission_USD,

		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else Summable_Provisional_Commission END,0)  as MONEY ) as Summable_Provisional_Commission,		
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else Summable_Provisional_Commission_USD END,0)  as MONEY ) as Summable_Provisional_Commission_USD,

		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else Summable_Deferred_Commission END,0)  as MONEY ) as Summable_Deferred_Commission,		
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else Summable_Deferred_Commission_USD END,0)  as MONEY ) as Summable_Deferred_Commission_USD,
		

		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_int_funds_gross END,0)  as MONEY ) as SUMMABLE_int_funds_gross,		
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_int_funds_gross_USD END,0)  as MONEY ) as SUMMABLE_int_funds_gross_USD,

		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_int_funds_wth END,0)  as MONEY ) as SUMMABLE_int_funds_wth,		
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_int_funds_wth_USD END,0)  as MONEY ) as SUMMABLE_int_funds_wth_USD,




		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_fire_prevent_fund END,0)  as MONEY ) as SUMMABLE_fire_prevent_fund,		
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_fire_prevent_fund_USD END,0)  as MONEY ) as SUMMABLE_fire_prevent_fund_USD,


		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_xch_diff END,0)  as MONEY ) as SUMMABLE_xch_diff,		
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_xch_diff_USD END,0)  as MONEY ) as SUMMABLE_xch_diff_USD,

		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_NO_CLM_RBT END,0)  as MONEY ) as SUMMABLE_NO_CLM_RBT,		
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0	else SUMMABLE_NO_CLM_RBT_USD END,0)  as MONEY ) as SUMMABLE_NO_CLM_RBT_USD,

		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0 else SUMMABLE_funds_withheld_premium END,0)  as MONEY ) as SUMMABLE_funds_withheld_premium,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0 else SUMMABLE_funds_withheld_premium_USD END,0)  as MONEY ) as SUMMABLE_funds_withheld_premium_USD,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0 else SUMMABLE_funds_released_premium END,0)  as MONEY ) as SUMMABLE_funds_released_premium,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0 else SUMMABLE_funds_released_premium_USD END,0)  as MONEY ) as SUMMABLE_funds_released_premium_USD,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0 else SUMMABLE_funds_withheld_losses END,0)  as MONEY ) as SUMMABLE_funds_withheld_losses,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0 else SUMMABLE_funds_withheld_losses_USD END,0)  as MONEY ) as SUMMABLE_funds_withheld_losses_USD,
		--CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0 else SUMMABLE_funds_released_losses END,0)  as MONEY ) as SUMMABLE_funds_released_losses,
		--CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0 else SUMMABLE_funds_released_losses_USD END,0)  as MONEY ) as SUMMABLE_funds_released_losses_USD,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0 else SUMMABLE_deferred_withheld END,0)  as MONEY ) as SUMMABLE_deferred_withheld,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0 else SUMMABLE_deferred_withheld_USD END,0)  as MONEY ) as SUMMABLE_deferred_withheld_USD,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0 else SUMMABLE_deferred_released END,0)  as MONEY ) as SUMMABLE_deferred_released,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then 0 else SUMMABLE_deferred_released_USD END,0)  as MONEY ) as SUMMABLE_deferred_released_USD,


		isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then Running_Total_UEPR								else 0 END,0)  AS Running_Total_CEDED_UEPR ,
		isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then Running_Total_DAC								else 0 END,0)  AS Running_Total_CEDED_DAC ,

		--CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then Running_Total_WRTN_PREM_USD						else 0 END,0)as MONEY )  AS Running_Total_CEDED_WRTN_PREM_USD ,
		--CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then Running_Total_WRTN_PREM							else 0 END,0)as MONEY )  AS Running_Total_CEDED_WRTN_PREM ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_WRTN_PREM								else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_WRTN_PREM_USD							else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then [SUMMABLE_WRTN_PREM_No_Claims_Rebate]			else 0 END,0)as MONEY ) AS [SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate] ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then [SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD]		else 0 END,0)as MONEY ) AS [SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD] ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then [SUMMABLE_WRTN_PREM_Reinstatement_Premium]		else 0 END,0)as MONEY ) AS [SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium] ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then [SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD]	else 0 END,0)as MONEY ) AS [SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD] ,

		isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_UEPR									else 0 END,0) AS SUMMABLE_CEDED_UEPR ,
		isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_DAC									else 0 END,0) AS SUMMABLE_CEDED_DAC ,

		CAST ($0 as MONEY )AS SUMMABLE_CEDED_UEPR_USD,
		CAST ($0 as MONEY )AS SUMMABLE_CEDED_DAC_USD,

		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_Brokerage								else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_Brokerage ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_Brokerage_USD							else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_Brokerage_USD ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_Commission								else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_Commission ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_Commission_USD							else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_Commission_USD ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_tax_nonrefund							else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_tax_nonrefund ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_tax_nonrefund_USD						else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_tax_nonrefund_USD ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_tax_on_prem							else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_tax_on_prem ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_tax_on_prem_USD						else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_tax_on_prem_USD ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_Tax_refund								else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_Tax_refund ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_Tax_refund_USD							else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_Tax_refund_USD ,





		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_Profit_Commission_Paid					else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_Profit_Commission_Paid ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_Profit_Commission_Paid_USD				else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_Profit_Commission_Paid_USD ,

		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_Sliding_Scale_Commission				else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_Sliding_Scale_Commission ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_Sliding_Scale_Commission_USD			else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_Sliding_Scale_Commission_USD ,

		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_Overrider_Commission					else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_Overrider_Commission ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_Overrider_Commission_USD				else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_Overrider_Commission_USD ,

		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_Provisional_Commission					else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_Provisional_Commission ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_Provisional_Commission_USD				else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_Provisional_Commission_USD ,

		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_Deferred_Commission					else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_Deferred_Commission ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_Deferred_Commission_USD				else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_Deferred_Commission_USD ,

		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_int_funds_gross						else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_int_funds_gross ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_int_funds_gross_USD					else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_int_funds_gross_USD ,

		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_int_funds_wth							else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_int_funds_wth ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_int_funds_wth_USD						else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_int_funds_wth_USD ,
		


		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_fire_prevent_fund						else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_fire_prevent_fund ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_fire_prevent_fund_USD					else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_fire_prevent_fund_USD ,


		
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_xch_diff							else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_xch_diff ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_xch_diff_USD						else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_xch_diff_USD ,

	
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_NO_CLM_RBT							else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_NO_CLM_RBT ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_NO_CLM_RBT_USD						else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_NO_CLM_RBT_USD ,

		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then SUMMABLE_funds_withheld_premium ELSE 0 END,0)  as MONEY ) as SUMMABLE_CEDED_funds_withheld_premium,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then SUMMABLE_funds_withheld_premium_USD ELSE 0 END,0)  as MONEY ) as SUMMABLE_CEDED_funds_withheld_premium_USD,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then SUMMABLE_funds_released_premium ELSE 0 END,0)  as MONEY ) as SUMMABLE_CEDED_funds_released_premium,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then SUMMABLE_funds_released_premium_USD ELSE 0 END,0)  as MONEY ) as SUMMABLE_CEDED_funds_released_premium_USD,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then SUMMABLE_funds_withheld_losses ELSE 0 END,0)  as MONEY ) as SUMMABLE_CEDED_funds_withheld_losses,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then SUMMABLE_funds_withheld_losses_USD ELSE 0 END,0)  as MONEY ) as SUMMABLE_CEDED_funds_withheld_losses_USD,
--		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then SUMMABLE_funds_released_losses ELSE 0 END,0)  as MONEY ) as SUMMABLE_CEDED_funds_released_losses,
--		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then SUMMABLE_funds_released_losses_USD ELSE 0 END,0)  as MONEY ) as SUMMABLE_CEDED_funds_released_losses_USD,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then SUMMABLE_deferred_withheld ELSE 0 END,0)  as MONEY ) as SUMMABLE_CEDED_deferred_withheld,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then SUMMABLE_deferred_withheld_USD ELSE 0 END,0)  as MONEY ) as SUMMABLE_CEDED_deferred_withheld_USD,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then SUMMABLE_deferred_released ELSE 0 END,0)  as MONEY ) as SUMMABLE_CEDED_deferred_released,
		CAST (isnull(CASE  B.assumed_ceded_flg WHEN 'C' then SUMMABLE_deferred_released_USD ELSE 0 END,0)  as MONEY ) as SUMMABLE_CEDED_deferred_released_USD

		,ROW_NUMBER() OVER(PARTITION BY b.CONTRACT_NBR,b.assumed_ceded_flg, b.TIRS_ORIG_CURR_CD,b.LOB_NAME ORDER BY b.reg_date) AS Row 
		,B.Row_Rate
		, cast ('TIRS'as varchar(20)) COLLATE Latin1_General_CI_AI as [Source]
		, cast('N/A' as varchar(200)) COLLATE Latin1_General_CI_AI as AdjustmentType,
		 H.t2_code as financial_lob,h.T7_CODE, H.T8_code,H.T9_CODE, H.InsurerCode, h.CLMS_PROCSS_CLM_DEPT, h.ICP_CEDED_FLG,H.RPT_OFF_NAME, H.ActuarialLob
		 ,[MBU],[L01],[L02]
		-- ,CAST(YEAR(H.reg_date) AS VARCHAR)  COLLATE Latin1_General_CI_AI  AS [l04]
		 ,'' COLLATE Latin1_General_CI_AI AS l04
		 ,CAST(NULL AS DATETIME) AS topside_reg_date 
		 ,  [L03],[L06],[l07],[L10],[GD1]
		 ,[RPTCURR1_CD]
		 ,[RPTCURR2_CD] 
		 , RPTCURR1 = CAST( iif (R.K1CURRENCY_CODE='USD',1, Rorig.ExchangeRate) * (1/NULLIF(RT1.ExchangeRate,0))  AS FLOAT)
		 , RPTCURR2=  CAST( IIF (R.K1CURRENCY_CODE='USD',1, Rorig.ExchangeRate) * (1/NULLIF(RT2.ExchangeRate,0))  AS FLOAT)
		 INTO #UL_TEMP
			FROM #A2 B
			left join TIRS_ACCONTING_PERIOD_T2_Code H 
		on	b.contract_nbr=	H.contract_nbr 
		and b.reg_date	  =	H.Reg_date
		and b.lob_name	  =	H.lob_name
		LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE R ON B.TIRS_ORIG_CURR_CD COLLATE DATABASE_DEFAULT =R.TIRS_CURRENCY_CODE COLLATE DATABASE_DEFAULT AND R.K1PERIOD_OF_TIME =b.reg_date
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC Rorig where Rorig.ISOCode COLLATE DATABASE_DEFAULT=R.K1CURRENCY_CODE  AND Rorig.JoinMonth=FORMAT(b.reg_date, 'yyyy/MM', 'en-US' )) Rorig
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC RT1 where RT1.ISOCode COLLATE DATABASE_DEFAULT=H.RPTCURR1_CD   AND RT1.JoinMonth=FORMAT(b.reg_date, 'yyyy/MM', 'en-US' )) RT1
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC RT2 where RT2.ISOCode COLLATE DATABASE_DEFAULT=H.RPTCURR2_CD   AND RT2.JoinMonth=FORMAT(b.reg_date, 'yyyy/MM', 'en-US' )) RT2

		--)

		CREATE clustered INDEX PIndex
		ON #UL_TEMP (CONTRACT_NBR, UNDERWRITING_YEAR, TIRS_UW_ASSM_CEDED_NAME, TIRS_ORIG_CURR_CD,LOB_NAME, reg_date, AdjustmentType);


		SELECT 
		U.TREATY_NBR,U.UNDERWRITING_YEAR,U.ceded_contract_NBR,U.CONTRACT_NBR,U.TIRS_ORIG_CURR_CD,U.TIRS_ORIG_CURR_NAME,U.lob_name,U.reg_date,U.solvency_II_regulatory_key,U.aslob,U.TIRS_UW_ASSM_CEDED_NAME
		,CAST(U.Running_Total_UEPR AS MONEY)Running_Total_UEPR
		,CAST(U.Running_Total_DAC AS MONEY)Running_Total_DAC
		,CAST(U.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES AS MONEY)SUMMABLE_WRTN_PREM_ALL_DOC_TYPES
		,CAST(U.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD AS MONEY)SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD
		
		,U.SUMMABLE_WRTN_PREM_No_Claims_Rebate,U.SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD,U.SUMMABLE_WRTN_PREM_Reinstatement_Premium,U.SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD,U.SUMMABLE_UEPR,U.SUMMABLE_DAC,U.SUMMABLE_UEPR_USD,U.SUMMABLE_UEPR_RPT_CURR1,U.SUMMABLE_UEPR_RPT_CURR2,U.SUMMABLE_DAC_USD,U.SUMMABLE_DAC_RPT_CURR1,U.SUMMABLE_DAC_RPT_CURR2,U.SUMMABLE_Brokerage,U.SUMMABLE_Brokerage_USD,U.SUMMABLE_Commission,U.SUMMABLE_Commission_USD,U.SUMMABLE_tax_nonrefund,U.SUMMABLE_tax_nonrefund_USD,U.SUMMABLE_tax_on_prem,U.SUMMABLE_tax_on_prem_USD,U.SUMMABLE_Tax_refund,U.SUMMABLE_Tax_refund_USD,U.Summable_Profit_Commission_Paid,U.Summable_Profit_Commission_Paid_USD,U.Summable_Sliding_Scale_Commission,U.Summable_Sliding_Scale_Commission_USD,U.Summable_Overrider_Commission,U.Summable_Overrider_Commission_USD,U.Summable_Provisional_Commission,U.Summable_Provisional_Commission_USD,U.Summable_Deferred_Commission,U.Summable_Deferred_Commission_USD,U.SUMMABLE_int_funds_gross,U.SUMMABLE_int_funds_gross_USD,U.SUMMABLE_int_funds_wth,U.SUMMABLE_int_funds_wth_USD,U.SUMMABLE_fire_prevent_fund,U.SUMMABLE_fire_prevent_fund_USD,U.SUMMABLE_xch_diff,U.SUMMABLE_xch_diff_USD,U.SUMMABLE_NO_CLM_RBT,U.SUMMABLE_NO_CLM_RBT_USD
		,U.SUMMABLE_funds_withheld_premium
		,U.SUMMABLE_funds_withheld_premium_USD
		,U.SUMMABLE_funds_released_premium
		,U.SUMMABLE_funds_released_premium_USD
		,U.SUMMABLE_funds_withheld_losses
		,U.SUMMABLE_funds_withheld_losses_USD
--		,U.SUMMABLE_funds_released_losses
--		,U.SUMMABLE_funds_released_losses_USD
		,U.SUMMABLE_deferred_withheld
		,U.SUMMABLE_deferred_withheld_USD
		,U.SUMMABLE_deferred_released
		,U.SUMMABLE_deferred_released_USD

		,CAST(U.Running_Total_CEDED_UEPR AS MONEY) Running_Total_CEDED_UEPR
		,CAST(U.Running_Total_CEDED_DAC AS MONEY) Running_Total_CEDED_DAC
		,U.SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES,U.SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD,U.SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate,U.SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD,U.SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium,U.SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD
		,U.SUMMABLE_CEDED_funds_withheld_premium
		,U.SUMMABLE_CEDED_funds_withheld_premium_USD
		,U.SUMMABLE_CEDED_funds_released_premium
		,U.SUMMABLE_CEDED_funds_released_premium_USD
		,U.SUMMABLE_CEDED_funds_withheld_losses
		,U.SUMMABLE_CEDED_funds_withheld_losses_USD
--		,U.SUMMABLE_CEDED_funds_released_losses
--		,U.SUMMABLE_CEDED_funds_released_losses_USD
		,U.SUMMABLE_CEDED_deferred_withheld
		,U.SUMMABLE_CEDED_deferred_withheld_USD
		,U.SUMMABLE_CEDED_deferred_released
		,U.SUMMABLE_CEDED_deferred_released_USD

		,CAST(U.SUMMABLE_CEDED_UEPR AS MONEY) SUMMABLE_CEDED_UEPR
		,CAST(U.SUMMABLE_CEDED_DAC AS MONEY) SUMMABLE_CEDED_DAC
		,U.SUMMABLE_CEDED_UEPR_USD,U.SUMMABLE_CEDED_DAC_USD,U.SUMMABLE_CEDED_Brokerage,U.SUMMABLE_CEDED_Brokerage_USD,U.SUMMABLE_CEDED_Commission,U.SUMMABLE_CEDED_Commission_USD,U.SUMMABLE_CEDED_tax_nonrefund,U.SUMMABLE_CEDED_tax_nonrefund_USD,U.SUMMABLE_CEDED_tax_on_prem,U.SUMMABLE_CEDED_tax_on_prem_USD,U.SUMMABLE_CEDED_Tax_refund,U.SUMMABLE_CEDED_Tax_refund_USD,U.SUMMABLE_CEDED_Profit_Commission_Paid,U.SUMMABLE_CEDED_Profit_Commission_Paid_USD,U.SUMMABLE_CEDED_Sliding_Scale_Commission,U.SUMMABLE_CEDED_Sliding_Scale_Commission_USD,U.SUMMABLE_CEDED_Overrider_Commission,U.SUMMABLE_CEDED_Overrider_Commission_USD,U.SUMMABLE_CEDED_Provisional_Commission,U.SUMMABLE_CEDED_Provisional_Commission_USD,U.SUMMABLE_CEDED_Deferred_Commission,U.SUMMABLE_CEDED_Deferred_Commission_USD,U.SUMMABLE_CEDED_int_funds_gross,U.SUMMABLE_CEDED_int_funds_gross_USD,U.SUMMABLE_CEDED_int_funds_wth,U.SUMMABLE_CEDED_int_funds_wth_USD,U.SUMMABLE_CEDED_fire_prevent_fund,U.SUMMABLE_CEDED_fire_prevent_fund_USD,U.SUMMABLE_CEDED_xch_diff,U.SUMMABLE_CEDED_xch_diff_USD,U.SUMMABLE_CEDED_NO_CLM_RBT,U.SUMMABLE_CEDED_NO_CLM_RBT_USD,U.Row,U.Row_Rate,U.Source,U.AdjustmentType,U.financial_lob,U.T7_CODE,U.T8_code,U.T9_CODE,U.InsurerCode,U.CLMS_PROCSS_CLM_DEPT,U.ICP_CEDED_FLG,U.RPT_OFF_NAME,U.ActuarialLob,U.MBU,U.L01,U.L02,U.l04,U.topside_reg_date,U.L03,U.L06,U.l07,U.L10,U.GD1,U.RPTCURR1_CD,U.RPTCURR2_CD,U.RPTCURR1,U.RPTCURR2,
		CAST (Blended_Rate as DECIMAL(18,12))  as Blended_Rate,
		--CAST (Blended_Rate_RPT_CURR1 as DECIMAL(18,12))  as Blended_Rate_RPT_CURR1,
		--CAST (Blended_Rate_RPT_CURR2 as DECIMAL(18,12))  as Blended_Rate_RPT_CURR2,
		CAST (U.Running_Total_UEPR * BR.Blended_Rate as MONEY )  AS Running_Total_UEPR_USD ,
		CAST (U.Running_Total_DAC * BR.Blended_Rate  as MONEY )  AS Running_Total_DAC_USD ,

		--CAST ( U.Running_Total_UEPR *  BR.Blended_Rate_RPT_CURR1  as MONEY )  AS Running_Total_UEPR_RPT_CURR1 ,
		--CAST ( U.Running_Total_DAC *   BR.Blended_Rate_RPT_CURR1  as MONEY )  AS Running_Total_DAC_RPT_CURR1 ,

		--CAST ( U.Running_Total_UEPR * BR.Blended_Rate_RPT_CURR2  as MONEY )  AS Running_Total_UEPR_RPT_CURR2 ,
		--CAST ( U.Running_Total_DAC *  BR.Blended_Rate_RPT_CURR2  as MONEY )  AS Running_Total_DAC_RPT_CURR2 ,

		CAST ( U.Running_Total_CEDED_UEPR * BR.Blended_Rate	AS MONEY )  AS Running_Total_CEDED_UEPR_USD ,
		CAST ( U.Running_Total_CEDED_DAC * BR.Blended_Rate	as MONEY )  AS Running_Total_CEDED_DAC_USD 
		into #underwriting_load 

		FROM #UL_TEMP U
				cross apply 
			(SELECT 
			 isnull(CAST ((cast(SUM(BB.SUMMABLE_WRTN_PREM_USD)AS decimal(18,7)) / cast(nullif(SUM (BB.SUMMABLE_WRTN_PREM),0)as decimal(18,7)) )as decimal(18,12)),1) as Blended_Rate--,
			 --CAST ((cast(SUM(BB.SUMMABLE_WRTN_PREM  * BB.RPTCURR1 )AS decimal(18,7)) / cast(nullif(SUM (BB.SUMMABLE_WRTN_PREM),0)as decimal(18,7)) )as decimal(18,12)) as Blended_Rate_RPT_CURR1,
			 --CAST ((cast(SUM(BB.SUMMABLE_WRTN_PREM  * BB.RPTCURR2 )AS decimal(18,7)) / cast(nullif(SUM (BB.SUMMABLE_WRTN_PREM),0)as decimal(18,7)) )as decimal(18,12)) as Blended_Rate_RPT_CURR2
			FROM 
			 #UL_TEMP as BB
			 where BB.Row_Rate <= U.Row_Rate
			 and  BB.CONTRACT_NBR=U.CONTRACT_NBR
			 and BB.TIRS_UW_ASSM_CEDED_NAME= U.TIRS_UW_ASSM_CEDED_NAME
			 and BB.TIRS_ORIG_CURR_CD=U.TIRS_ORIG_CURR_CD
			) as BR
		order by  U.CONTRACT_NBR,U.TIRS_ORIG_CURR_CD,U.LOB_NAME, U.reg_date

		DROP TABLE #UL_TEMP;


		--SELECT contract_NBR,mbu,TIRS_ORIG_CURR_NAME, REG_DATE,[RPTCURR1_CD],RPTCURR1_CD,Blended_Rate_RPT_CURR1,RPTCURR1,Running_Total_UEPR_RPT_CURR1,SUMMABLE_UEPR_RPT_CURR1  FROM #underwriting_load WHERE CONTRACT_NBR='179382014'

		--ALTER TABLE #underwriting_load  alter column contract_NBR varchar(25)  collate database_default   NOT NULL   

		CREATE clustered INDEX PIndex
		ON #underwriting_load (CONTRACT_NBR, UNDERWRITING_YEAR, TIRS_UW_ASSM_CEDED_NAME, TIRS_ORIG_CURR_CD,LOB_NAME, reg_date, AdjustmentType);
		
		-- LOGIC TO DETERMINE SUMMABLE UEPR USD BASED ON the Running_Total_UEPR_USD, because of the blended rate you must first determine the Running total before determing the summable.
		DECLARE @movement Money
		SET @movement = 0
		DECLARE @previous_total Money
		SET @previous_total = 0

		UPDATE #underwriting_load
		SET   
				 @movement =  SUMMABLE_UEPR_USD =   isnull(Running_Total_UEPR_USD,0) - CASE WHEN [ROW] = 1 then 0 else @previous_total END 
				,@previous_total = isnull(Running_Total_UEPR_USD,0)
		FROM #underwriting_load

		--  Same logic as above only for CEDED UEPR
		
		SET @movement = 0
		SET @previous_total = 0


		UPDATE #underwriting_load
		SET   
				 @movement =  SUMMABLE_CEDED_UEPR_USD =   isnull(RUNNING_TOTAL_CEDED_UEPR_USD,0) - CASE WHEN [ROW] = 1 then 0 else @previous_total END 
				,@previous_total = isnull(RUNNING_TOTAL_CEDED_UEPR_USD,0)
		FROM #underwriting_load

		--  Same logic as above only for  UEPR RPT CURR 1/2
		
		SET @movement = 0
		SET @previous_total = 0


		--UPDATE #underwriting_load
		--SET   
		--		 @movement =  SUMMABLE_UEPR_RPT_CURR1 = iif(isnull([RPTCURR1_CD],'')<>'',  isnull(Running_Total_UEPR_RPT_CURR1,0) - CASE WHEN [ROW] = 1 then 0 else @previous_total END ,0)
		--		,@previous_total = isnull(Running_Total_UEPR_RPT_CURR1,0)
		--FROM #underwriting_load

		--SET @movement = 0
		--SET @previous_total = 0


		--UPDATE #underwriting_load
		--SET   
		--		 @movement = SUMMABLE_UEPR_RPT_CURR2 = iif(isnull([RPTCURR2_CD],'')<>'',  isnull(Running_Total_UEPR_RPT_CURR2,0) - CASE WHEN [ROW] = 1 then 0 else @previous_total END ,0)
		--		,@previous_total = isnull(Running_Total_UEPR_RPT_CURR2,0)
		--FROM #underwriting_load

		---- Same logic as above only for DAC

		--SET @movement = 0
		--SET @previous_total = 0

		
		UPDATE #underwriting_load
		SET   
				 @movement =  SUMMABLE_DAC_USD =   isnull(Running_Total_DAC_USD,0) - CASE WHEN [ROW] = 1 then 0 else @previous_total END 
				,@previous_total = isnull(Running_Total_DAC_USD,0)
		FROM #underwriting_load

		-- Same logic as above only for DAC RPT CURR 1 and 2

		SET @movement = 0
		SET @previous_total = 0

		
		--UPDATE #underwriting_load
		--SET   
		--		 @movement =  SUMMABLE_DAC_RPT_CURR1 = iif(isnull([RPTCURR1_CD],'')<>'',  isnull(Running_Total_DAC_RPT_CURR1,0) - CASE WHEN [ROW] = 1 then 0 else @previous_total END ,0)
		--		,@previous_total = isnull(Running_Total_DAC_RPT_CURR1,0)
		--FROM #underwriting_load

		--SET @movement = 0
		--SET @previous_total = 0

		
		--UPDATE #underwriting_load
		--SET   
		--		 @movement =  SUMMABLE_DAC_RPT_CURR2 = iif(isnull([RPTCURR2_CD],'')<>'',  isnull(Running_Total_DAC_RPT_CURR2,0) - CASE WHEN [ROW] = 1 then 0 else @previous_total END ,0)
		--		,@previous_total = isnull(Running_Total_DAC_RPT_CURR2,0)
		--FROM #underwriting_load

		---- Same logic as above only for Ceded DAC

		--SET @movement = 0
		--SET @previous_total = 0

		
		UPDATE #underwriting_load
		SET   
				 @movement =  SUMMABLE_CEDED_DAC_USD =   isnull(Running_Total_CEDED_DAC_USD,0) - CASE WHEN [ROW] = 1 then 0 else @previous_total END 
				,@previous_total = isnull(Running_Total_CEDED_DAC_USD,0)
		FROM #underwriting_load

	
		SELECT distinct plcy_SRC,RPT_OFF_NAME, DIV_NAME,SUB_DEPT_CD,PRO_RATA_XOL_NAME,TRTY_FAC_NAME,DEPT_NAME, DEPT_CD,ICPFLAG,
		 contract_NBR, Contract_Reference, actuariallob, sub_dept_name,Financial_LOB, SunBranchCode AS t7_code,SIF_OIF as T8_CODE ,t9_code, insurercode,CEDNG_COMPANY_NAME
		 ,INCEPT_DT
		 INTO #mapping
		 FROM edw_preprod.dbo.MAP_CONTRACT_EDW
		where plcy_SRC='OPENBOX' 
		  and CNTRCT_SEC='$NOOID'

		
		SELECT TIRS_ORIG_CURR_CD COLLATE Latin1_General_CI_AI TIRS_ORIG_CURR_CD ,	
			M.CONTRACT_REFERENCE AS Contract_Number,
			M.CEDNG_COMPANY_NAME,
			MAP_REGT_DT.K1PERIOD_OF_TIME AS Registration_Date, 
			SUM(FACT_ACCT.WRTN_PREM_USD) AS WRTN_PREM_USD,
			SUM(FACT_ACCT.WRTN_PREM) AS WRTN_PREM,
			sum(FACT_ACCT.TIRS_ACCT_BRKRG_USD) AS Brokerage_USD,
			sum(FACT_ACCT.COMM_USD) AS Commission_USD, 
			sum(FACT_ACCT.PREM_TAX_USD) AS Premium_Tax_USD,
			SUM(FACT_ACCT.TAX_NON_REFUND_USD) AS TAX_NON_REFUND_USD,

			sum(FACT_ACCT.TIRS_ACCT_BRKRG) AS Brokerage,
			sum(FACT_ACCT.COMM) AS Commission, 
			sum(FACT_ACCT.PREM_TAX) AS Premium_Tax,

			SUM(FACT_ACCT.TAX_NON_REFUND) AS TAX_NON_REFUND
			INTO #openbox_Brok_Comm_Tax
			from
			EDW_PREPROD.dbo.MAP_CONTRACT_edw M INNER JOIN 
			EDW_PREPROD.dbo.ATT_CNTRCT_SEC A ON A.BE_ID = M.CNTRCT_SEC  INNER JOIN 
			EDW_PREPROD.WHSUSR.RS_RI_Acct FACT_ACCT  ON   FACT_ACCT.CONTRACT_OID = M.BE_ID  INNER JOIN 
            [EDW_PREPROD]..MAP_TIRS_ORIG_CURR  MAP_TIRS_ORIG_CURR ON   MAP_TIRS_ORIG_CURR.BE_ID=FACT_ACCT.TIRS_ORIG_TIRS_ORIG_CURR_  INNER JOIN 
			EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT ON  MAP_REGT_DT.BE_ID = FACT_ACCT.TIRS_ACCT_RGTN_DAY__OID
			WHERE
			M.START_DATE <= getdate() 
			and M.END_DATE > getdate() 
			and A.START_DATE <= getdate() 
			and A.END_DATE > getdate()  
			AND M.CONTRACT_NBR LIKE 'P%' 
			group BY 	M.CONTRACT_REFERENCE , TIRS_ORIG_CURR_CD,
			MAP_REGT_DT.K1PERIOD_OF_TIME,M.CEDNG_COMPANY_NAME

		
		SELECT E.policyNumber, E.AccountingDate ,E.OriginalCurrencyCode,R.CURRENCY_NAME, yoa,businesstype,
		CAST (SUM(E.GrossWrittenPremiumUSD) as money) as GrossWrittenPremiumUSD,
		cast (SUM(E.GrossWrittenPremiumUSDUnearned) as money) as GrossWrittenPremiumUSDUnearned,
		cast (SUM(E.[TotalDeductionsUSDUNEarned]) as money) as [TotalDeductionsUSDUNEarned], 
		
		CAST (SUM(E.GrossWrittenPremiumOrig) as money) as GrossWrittenPremiumOrig,
		cast (SUM(E.GrossWrittenPremiumOrigUnearned) as money) as GrossWrittenPremiumOrigUnearned,
		cast (SUM(E.TotalDeductionsOrigUnearned) as money) as TotalDeductionsOrigUnearned
		INTO #EGL
		  from edw_preprod.lloyds.tbl_ep_gp_llyds E 
		  OUTER APPLY (SELECT TOP 1 R.TIRS_CURRENCY_CODE, R.CURRENCY_NAME  FROM EDW_PREPROD.dbo.EDW_TIRS_ROE   R WHERE E.OriginalCurrencyCode=R.TIRS_CURRENCY_CODE ORDER BY R.K1PERIOD_OF_TIME desc)	 R	
		   WHERE businesstype='Assumed'
			and PolicySource='Openbox'
		  GROUP BY E.policyNumber, E.AccountingDate ,E.OriginalCurrencyCode,yoa,businesstype,R.CURRENCY_NAME


	;WITH openbox AS (
		select 
		'OB' as [TREATY_NBR],
		 E.YOA as [UNDERWRITING_YEAR],
		 M.contract_NBR,
		E.OriginalCurrencyCode as [TIRS_ORIG_CURR_CD],
		E.CURRENCY_NAME  as [TIRS_ORIG_CURR_NAME],
		'N/A' as lob_name,
		actuariallob,
		AccountingDate as [reg_date],
		 '0' as aslob,
		CAST ((E.GrossWrittenPremiumUSD) as money) as [SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],	
	--	CAST (SUM(BCT.WRTN_PREM_USD) as money) as [SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],
		cast ((GrossWrittenPremiumUSDUnearned) as money) as [SUMMABLE_UEPR_USD],
		cast (([TotalDeductionsUSDUNEarned]) as money)*-1 as [SUMMABLE_DAC_USD],
		
		CAST ((E.GrossWrittenPremiumOrig) as money) as [SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],
	--	CAST (SUM(BCT.WRTN_PREM) as money) as [SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],
		cast ((GrossWrittenPremiumOrigUnearned) as money) as [SUMMABLE_UEPR],
		cast ((TotalDeductionsOrigUnearned) as money)*-1 as [SUMMABLE_DAC]
		,1 as [Blended_Rate]
		,'OPENBOX' as [SOURCE]
		,'N/A' [AdjustmentType]
		,businesstype TIRS_UW_ASSM_CEDED_NAME
		,M.Financial_LOB
		,M.t7_code
		,M.T8_Code
		,M.T9_code
		,M.InsurerCode
		,M.ICPFLAG ICP_CEDED_FLG
		,solII.solvency_II_regulatory_key
		,cast ((BCT.Brokerage_USD) as money)		AS		SUMMABLE_Brokerage_USD
		,cast ((BCT.Commission_USD) as money)		AS		SUMMABLE_Commission_USD
		,cast ((BCT.Premium_Tax_USD) as money)		AS		SUMMABLE_tax_on_prem_USD	
		,cast ((BCT.TAX_NON_REFUND_USD) as money)	as		SUMMABLE_tax_nonrefund_USD	

		,cast ((BCT.Brokerage) as money)			AS		SUMMABLE_Brokerage
		,cast ((BCT.Commission) as money)			AS		SUMMABLE_Commission
		,cast ((BCT.Premium_Tax) as money)			AS		SUMMABLE_tax_on_prem
		,cast ((BCT.TAX_NON_REFUND) as money)		AS		SUMMABLE_tax_nonrefund

		,M.RPT_OFF_NAME
		,'LYC' MBU
		,'LSL' L01
		,LMAP.L02
		,LMAP.L03 
		,'' AS L04
		,'LLON' L06
		,SOLII_L.Fairfax_LOB_LCode+isnull(CM.FairFaxAbbrv_Code,'ZZZ') AS L07
		,CAST(yoa AS CHAR(4))L10
		,'OPENBOX'  [GD1]
		,'GBP' [RPTCURR1_CD]
		,NULL [RPTCURR2_CD]
		,RPTCURR1 = CAST( iif (E.OriginalCurrencyCode='USD',1, R.EXCHANGERATE) *( 1/RT1.EXCHANGERATE) AS FLOAT) 
		,NULL RPTCURR2
		,SUM(E.GrossWrittenPremiumOrigUnearned) OVER (PARTITION BY  M.contract_NBR,E.OriginalCurrencyCode  ORDER BY E.AccountingDate) *	 SUM(  (E.GrossWrittenPremiumOrig * CAST( iif (E.OriginalCurrencyCode='USD',1, R.EXCHANGERATE) *( 1/RT1.EXCHANGERATE) AS FLOAT))  )OVER (PARTITION BY  M.contract_NBR,E.OriginalCurrencyCode  ORDER BY E.AccountingDate) / NULLIF(SUM( E.GrossWrittenPremiumOrig )OVER (PARTITION BY  M.contract_NBR,E.OriginalCurrencyCode  ORDER BY E.AccountingDate),0) UEPR_Run_Tot_RPT_CURR1
		,SUM(E.TotalDeductionsOrigUnearned)     OVER (PARTITION BY  M.contract_NBR,E.OriginalCurrencyCode  ORDER BY E.AccountingDate) *	 SUM(  (E.GrossWrittenPremiumOrig * CAST( iif (E.OriginalCurrencyCode='USD',1, R.EXCHANGERATE) *( 1/RT1.EXCHANGERATE) AS FLOAT))  )OVER (PARTITION BY  M.contract_NBR,E.OriginalCurrencyCode  ORDER BY E.AccountingDate) / NULLIF(SUM( E.GrossWrittenPremiumOrig )OVER (PARTITION BY  M.contract_NBR,E.OriginalCurrencyCode  ORDER BY E.AccountingDate),0) DAC_Run_Tot_RPT_CURR1
		  FROM #EGL E
		  left join #Mapping M on M.Contract_Reference = E.policyNumber
		  left join #openbox_Brok_Comm_Tax BCT on M.Contract_Reference=BCT.Contract_Number
		  and E.AccountingDate=BCT.Registration_Date
		  and BCT.TIRS_ORIG_CURR_CD=E.OriginalCurrencyCode
		  LEFT  JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl solII on 
		  solII.source = M.PLCY_SRC and
		  isnull(solII.branch_name,'Uncoded') = isnull(M.RPT_OFF_NAME,'Uncoded') and
		  isnull(solII.product_group_name,'Uncoded') = isnull(M.DIV_NAME,'Uncoded') and
		  isnull(solII.product_department_name,'Uncoded') = isnull(M.DEPT_NAME,'Uncoded') and
		  isnull(solII.product_department_code,'Uncoded') = isnull(M.DEPT_CD,'Uncoded') and
		  isnull(solII.lob_name,'Uncoded') = isnull(M.SUB_DEPT_NAME,'Uncoded') and
		  isnull(solII.lob_code,'Uncoded') = isnull(M.SUB_DEPT_CD,'Uncoded') and
		  isnull(solII.prorata_or_xol,'Uncoded') = isnull(M.PRO_RATA_XOL_NAME,'Uncoded') and
		  isnull(solII.treaty_or_fav,'Uncoded') = isnull(M.TRTY_FAC_NAME,'Uncoded') and
		  isnull(solII.property_or_casualty,'Uncoded') = isnull(case when M.DIV_NAME like '%property%' then 'PROPERTY'
		  when M.DIV_NAME like '%marine%' then 'PROPERTY'
		  else 'CASUALTY' END,'Uncoded') and
		  solII.assumed_or_direct = 'assumed'
			AND COALESCE(solII.InceptionFrom, M.INCEPT_DT, '1 Jan 1900') <= COALESCE(M.INCEPT_DT, '1 Jan 1900')
			AND COALESCE(solII.InceptionTo, M.INCEPT_DT, '1 Jan 1900') >= COALESCE(M.INCEPT_DT, '1 Jan 1900')
		  left join EDW_PREPROD..solvency_II_regulatory_lookup SOLII_L on SOLII_L.solvency_II_regulatory_key=solII.solvency_II_regulatory_key
		  left join MDS.MDM.Ceding_Company CM on CM.Code=M.CEDNG_COMPANY_NAME collate database_default
		  	OUTER APPLY ( SELECT TOP 1 * FROM  DM_DataStandard.TIRS.l02_L03_mapping LMAP WHERE 1=1
				AND ISNULL(NULLIF(CAST( LMAP.rpt_ofc_nm		AS VARCHAR(100)),'%') ,ISNULL(M.RPT_OFF_NAME COLLATE DATABASE_DEFAULT,''))			 = ISNULL(M.RPT_OFF_NAME COLLATE DATABASE_DEFAULT,'')
				AND ISNULL(NULLIF(CAST( LMAP.DIV_NAME		AS VARCHAR(100)),'%') ,ISNULL(M.DIV_NAME COLLATE DATABASE_DEFAULT ,''))				 = ISNULL(M.DIV_NAME COLLATE DATABASE_DEFAULT,'')
				AND ISNULL(NULLIF(CAST( LMAP.DEPT_NAME		AS VARCHAR(100)),'%') ,ISNULL(M.DEPT_NAME COLLATE DATABASE_DEFAULT ,''))			 = ISNULL(M.DEPT_NAME COLLATE DATABASE_DEFAULT,'')
				AND ISNULL(NULLIF(CAST( LMAP.SUB_DEPT_NAME  AS VARCHAR(100)),'%') ,ISNULL(M.SUB_DEPT_NAME COLLATE DATABASE_DEFAULT,''))			 = ISNULL(M.SUB_DEPT_NAME COLLATE DATABASE_DEFAULT,'')
				AND ISNULL(NULLIF(CAST( LMAP.YearOfAccount  AS VARCHAR(100)),'%') ,ISNULL(cast (E.YOA  AS char(4))  ,'')) = ISNULL(cast (E.YOA  as char(4)) ,'')
				AND ISNULL(NULLIF(CAST( LMAP.t9			    AS VARCHAR(100)),'%') ,ISNULL(M.t9_code  COLLATE DATABASE_DEFAULT,''))				 = ISNULL(M.t9_code COLLATE DATABASE_DEFAULT,'')
				AND ISNULL(NULLIF(CAST( LMAP.PolicySource   AS VARCHAR(100)),'%') ,ISNULL(M.PLCY_SRC  COLLATE DATABASE_DEFAULT,''))				 = ISNULL(M.PLCY_SRC COLLATE DATABASE_DEFAULT,'')
				ORDER BY Priority_Key DESC 
			) LMAP
			LEFT JOIN #LGC R ON R.ISOCode COLLATE DATABASE_DEFAULT=E.OriginalCurrencyCode AND R.JoinMonth=FORMAT(AccountingDate, 'yyyy/MM', 'en-US' )
			LEFT JOIN #LGC RT1 ON RT1.ISOCode COLLATE DATABASE_DEFAULT='GBP' AND RT1.JoinMonth=FORMAT(AccountingDate, 'yyyy/MM', 'en-US' )
		)


	INSERT INTO #underwriting_load
				   ([TREATY_NBR]
				   ,[UNDERWRITING_YEAR]
				   ,[CONTRACT_NBR]
				   ,[TIRS_ORIG_CURR_CD]
				   ,[TIRS_ORIG_CURR_NAME]
				   ,[lob_name]
				   ,actuariallob
				   ,[reg_date]
				   ,[aslob]
				   ,[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD]
				   ,[SUMMABLE_UEPR_USD]
				   ,[SUMMABLE_DAC_USD]

				   ,[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES]
				   ,[SUMMABLE_UEPR]
				   ,[SUMMABLE_DAC]

				   ,[Blended_Rate]
				   ,[SOURCE]
				   ,[AdjustmentType]
				   ,[TIRS_UW_ASSM_CEDED_NAME]
				   ,[financial_Lob]
				   ,[T7_CODE]
				   ,[T8_CODE]
				   ,[T9_CODE]
				   ,[InsurerCode]
				   ,ICP_CEDED_FLG
				   ,solvency_II_regulatory_key
				   ,SUMMABLE_Brokerage_USD
				   ,SUMMABLE_Commission_USD
				   ,SUMMABLE_tax_on_prem_USD
				   ,SUMMABLE_tax_nonrefund_USD


   				   ,SUMMABLE_Brokerage
				   ,SUMMABLE_Commission
				   ,SUMMABLE_tax_on_prem
				   ,SUMMABLE_tax_nonrefund

				   ,RPT_OFF_NAME
				   ,[MBU],[L01],[L02],[L03],[l04], [L06],[l07],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD],[RPTCURR1] ,RPTCURR2
				   ,SUMMABLE_UEPR_RPT_CURR1
				   ,SUMMABLE_DAC_RPT_CURR1
				   )    

		SELECT 
		[TREATY_NBR]
				   ,[UNDERWRITING_YEAR]
				   ,[CONTRACT_NBR]
				   ,[TIRS_ORIG_CURR_CD]
				   ,[TIRS_ORIG_CURR_NAME]
				   ,[lob_name]
				   ,actuariallob
				   ,[reg_date]
				   ,[aslob]
				   ,[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD]
				   ,[SUMMABLE_UEPR_USD]
				   ,[SUMMABLE_DAC_USD]

				   ,[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES]
				   ,[SUMMABLE_UEPR]
				   ,[SUMMABLE_DAC]

				   ,[Blended_Rate]
				   ,[SOURCE]
				   ,[AdjustmentType]
				   ,[TIRS_UW_ASSM_CEDED_NAME]
				   ,[financial_Lob]
				   ,[T7_CODE]
				   ,[T8_CODE]
				   ,[T9_CODE]
				   ,[InsurerCode]
				   ,ICP_CEDED_FLG
				   ,solvency_II_regulatory_key
				   ,SUMMABLE_Brokerage_USD
				   ,SUMMABLE_Commission_USD
				   ,SUMMABLE_tax_on_prem_USD
				   ,SUMMABLE_tax_nonrefund_USD


   				   ,SUMMABLE_Brokerage
				   ,SUMMABLE_Commission
				   ,SUMMABLE_tax_on_prem
				   ,SUMMABLE_tax_nonrefund

				   ,RPT_OFF_NAME
				   ,[MBU],[L01],[L02],[L03],[l04], [L06],[l07],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD],[RPTCURR1] ,RPTCURR2
				   ,isnull(UEPR_Run_Tot_RPT_CURR1,0) -  ISNULL(LAG(UEPR_Run_Tot_RPT_CURR1) OVER (PARTITION BY CONTRACT_NBR,TIRS_ORIG_CURR_CD  ORDER BY reg_date ),0) UEPR_RPT_CURR1
				   ,isnull(DAC_Run_Tot_RPT_CURR1,0) -  ISNULL(LAG(DAC_Run_Tot_RPT_CURR1) OVER (PARTITION BY CONTRACT_NBR,TIRS_ORIG_CURR_CD  ORDER BY reg_date ),0) DAC_RPT_CURR1
				 FROM openbox

		DROP TABLE #EGL
		DROP TABLE #Mapping
		DROP TABLE #openbox_Brok_Comm_Tax;

	--	SELECT reg_date,TIRS_ORIG_CURR_NAME,RPTCURR1_CD  FROM EDW_PREPrOD..RS_TIRS_UNDERWRITING where RPTCURR1_CD <> '' AND RPTCURR1 IS NULL
	
	--SELECT unmatched_FIELDS, RPTCURR1,	RPTCURR1_CD FROM EDW_PREPrOD..RS_TIRS_UNDERWRITING where unmatched_FIELDS <>''

		
		--- ADD TOPSIDE DATA
			WITH a AS (
				SELECT H.Contract_NBR ,H.lob_name,P.accounting_period_date reg_DATE 
				, actuariallob= COALESCE(AME.ActuarialLob,AM.ActuarialLob)  
				, prioractuariallob= LAG(COALESCE(AME.ActuarialLob,AM.ActuarialLob) ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

				, IM.InsurerCode
				, priorInsurerCode= LAG(IM.InsurerCode ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)


				, H.T2_CODE
				, priorT2_CODE= LAG(T2_CODE ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

				, H.T7_CODE
				, priorT7_CODE= LAG(T7_CODE ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

				, H.T9_CODE
				, priorT9_CODE= LAG(T9_CODE ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)
	
				, H.T8_CODE
				, priorT8_CODE= LAG(T8_CODE ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

				, H.ASLOB
				, priorASLOB= LAG(ASLOB ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

	
				, H.CLMS_PROCSS_CLM_DEPT
				, priorCLMS_PROCSS_CLM_DEPT= LAG(CLMS_PROCSS_CLM_DEPT ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

				, H.ICP_CEDED_FLG
				, priorICP_CEDED_FLG= LAG(ICP_CEDED_FLG ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

				, H.RPT_OFF_NAME
				, priorRPT_OFF_NAME= LAG(RPT_OFF_NAME ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)
	
				, H.mbu
				, priormbu= LAG(mbu ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

				,h.GD1
				, priorGD1= LAG(GD1 ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)
		
				,H.L01
				, priorL01= LAG(L01 ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

				,H.l02
				, priorl02= LAG(l02 ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)
	
				,H.l03
				, priorl03= LAG(l03 ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)
	
				,H.L06
				, priorL06= LAG(L06 ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

				,H.L07
				, priorL07= lag(L07 ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

				,H.L10
				, priorL10= LAG(L10 ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

				,H.RPTCURR1_CD
				, priorRPTCURR1_CD= LAG(RPTCURR1_CD ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

				,H.RPTCURR2_CD
				, priorRPTCURR2_CD= LAG(RPTCURR2_CD ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

				FROM 
				Insight.dbo.accounting_periods P 
				inner JOIN EDW_PREPROD..T_Code_History  H on DATEADD(DAY,1,P.accounting_period_close_date) > H.START_DATE and DATEADD(DAY,1,P.accounting_period_close_date) < H.end_date
					LEFT JOIN EDW_Staging..TIRS_ActuarialLobMapping AM ON AM.rpt_ofc_nm=H.RPT_OFF_NAME AND AM.division_nm=H.DIV_NAME AND AM.dept_nm=H.DEPT_NAME AND AM.sub_dept_nm=H.SUB_DEPT_NAME AND AM.UNDERWRITING_YEAR=RIGHT(RTRIM(h.Contract_NBR),4) COLLATE DATABASE_DEFAULT
					LEFT JOIN EDW_Staging..TIRS_ActuarialLobMapping_Exceptions AME ON AME.CONTRACT_NBR=H.Contract_NBR 
					LEFT JOIN EDW_Staging..TIRS_InsurerCodeMapping IM ON IM.rpt_ofc_nm=H.RPT_OFF_NAME
				 AND P.accounting_period_date < GETDATE()+45
			)



			,B AS (
			SELECT * 
			,IIF(actuariallob			 <> prioractuariallob, 'Actuariallob-','') + 
			 IIF(a.InsurerCode			 <> priorInsurerCode, 'InsurerCode-','') + 
			 IIF(T2_CODE				 <> priorT2_code, 'T2_CODE-','') + 
			 IIF(T7_CODE				 <> priorT7_CODE, 'T7_CODE-','') + 
			 IIF(T9_CODE				 <> priorT9_CODE, 'T9_CODE-','') + 
			 IIF(T8_CODE				 <> priorT8_CODE, 'T8_CODE-','') + 
			 --IIF(ASLOB					 <> priorASLOB, 'ASLOB-','') + 
			 IIF(CLMS_PROCSS_CLM_DEPT    <> priorCLMS_PROCSS_CLM_DEPT, 'CLMS_PROCSS_CLM_DEPT-','') + 
			 IIF(ICP_CEDED_FLG			<> priorICP_CEDED_FLG, 'ICP_CEDED_FLG-','') + 
			 IIF(RPT_OFF_NAME			 <> priorRPT_OFF_NAME, 'RPT_OFF_NAME-','') + 
			 IIF(GD1					 <> priorGD1, 'GD1-','') + 
			 IIF(RPTCURR1_CD			 <> priorRPTCURR1_CD, 'RPTCURR1_CD-','') + 
			 IIF(RPTCURR2_CD			 <> priorRPTCURR2_CD, 'RPTCURR2_CD-','') + 
			 IIF(MBU					 <> priormbu, 'MBU-','') + 
			 IIF(L01					 <> priorL01, 'L01-','') + 
			 IIF(l02					 <> priorl02, 'l02-','') + 
			 IIF(l03					 <> priorl03, 'l03-','') + 
			 IIF(L06					 <> priorL06, 'L06-','') + 
			 IIF(L07					 <> priorL07, 'L07-','') + 
			 IIF(L10					 <> priorL10, 'L10-','') +  'Flip' AS AdjustmentType -- FORMAT( a.reg_DATE, 'MM/yy', 'en-US' ) +
			FROM A WHERE 
			(
				actuariallob			 <> prioractuariallob
			OR InsurerCode				 <> priorInsurerCode
			OR T2_CODE					 <> priorT2_code
			OR T7_CODE					 <> priorT7_CODE
			OR T9_CODE					 <> priorT9_CODE
			OR T8_CODE					 <> priorT8_CODE
			--OR ASLOB					 <> priorASLOB
			OR CLMS_PROCSS_CLM_DEPT      <> priorCLMS_PROCSS_CLM_DEPT
			OR ICP_CEDED_FLG			 <> priorICP_CEDED_FLG
			OR GD1						 <> priorGD1
			OR RPT_OFF_NAME				 <> priorRPT_OFF_NAME
			OR MBU						 <> priormbu
			OR L01						 <> priorL01
			OR l02						 <> priorl02
			OR l03						 <> priorl03
			OR L06						 <> priorL06
			OR L07						 <> priorL07
			OR L10						 <> priorL10
			OR RPTCURR1_CD				 <> priorRPTCURR1_CD
			OR RPTCURR2_CD				 <> priorRPTCURR2_CD
			)
			)


			SELECT 
			U.TREATY_NBR,
			U.UNDERWRITING_YEAR,
			U.CONTRACT_NBR,
			U.TIRS_ORIG_CURR_CD,
			U.TIRS_ORIG_CURR_NAME,
			U.lob_name,
			B.reg_date,
			U.reg_date AS Topside_Reg_Date,
			B.aslob,
			B.CLMS_PROCSS_CLM_DEPT,
			B.ICP_CEDED_FLG,
			U.TIRS_UW_ASSM_CEDED_NAME,
			U.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES,
			U.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD,
			U.SUMMABLE_WRTN_PREM_No_Claims_Rebate,
			U.SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD,
			U.SUMMABLE_WRTN_PREM_Reinstatement_Premium,
			U.SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD,
			U.SUMMABLE_UEPR,
			U.SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES,
			U.SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD,
			U.SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate,
			U.SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD,
			U.SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium,
			U.SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD,
			
			U.SUMMABLE_CEDED_UEPR,
			U.Blended_Rate,
			U.SUMMABLE_UEPR_USD,
			U.SUMMABLE_CEDED_UEPR_USD,
			U.SUMMABLE_DAC_USD,
			U.SUMMABLE_DAC,
			U.SUMMABLE_CEDED_DAC_USD,
			U.SUMMABLE_CEDED_DAC,
			U.Source,
			'' AS MATCH_SOURCE_FLAG,
			IIF( ISNULL(NULLIF(U.AdjustmentType,'N/A'),'')='','',ISNULL(NULLIF(U.AdjustmentType,'N/A'),'')+' -') +  B.AdjustmentType +' '+  FORMAT( B.reg_DATE, 'MM/yy', 'en-US' ) + ' Plus from '+FORMAT( U.reg_DATE, 'MM/yy', 'en-US' ) AS AdjustmentType ,
			B.actuariallob,
			B.T2_CODE,
			B.T7_CODE,
			B.T8_CODE,
			B.T9_CODE,
			B.InsurerCode,
			U.SUMMABLE_Brokerage,
			U.SUMMABLE_Brokerage_USD,
			U.SUMMABLE_Commission,
			U.SUMMABLE_Commission_USD,
			U.SUMMABLE_tax_nonrefund,
			U.SUMMABLE_tax_nonrefund_USD,
			U.SUMMABLE_tax_on_prem,
			U.SUMMABLE_tax_on_prem_USD,
			U.SUMMABLE_Tax_refund,
			U.SUMMABLE_Tax_refund_USD,
			U.SUMMABLE_CEDED_Brokerage,
			U.SUMMABLE_CEDED_Brokerage_USD,
			U.SUMMABLE_CEDED_Commission,
			U.SUMMABLE_CEDED_Commission_USD,
			U.SUMMABLE_CEDED_tax_nonrefund,
			U.SUMMABLE_CEDED_tax_nonrefund_USD,
			U.SUMMABLE_CEDED_tax_on_prem,
			U.SUMMABLE_CEDED_tax_on_prem_USD,
			U.SUMMABLE_CEDED_Tax_refund,
			U.SUMMABLE_CEDED_Tax_refund_USD,
			'' AS Unmatched_Fields,
			--NULL,
			U.solvency_II_regulatory_key,
			U.SUMMABLE_Profit_Commission_Paid,
			U.SUMMABLE_Profit_Commission_Paid_USD,
			U.SUMMABLE_CEDED_Profit_Commission_Paid,
			U.SUMMABLE_CEDED_Profit_Commission_Paid_USD,
			U.SUMMABLE_Sliding_Scale_Commission,
			U.SUMMABLE_Sliding_Scale_Commission_USD,
			U.SUMMABLE_CEDED_Sliding_Scale_Commission,
			U.SUMMABLE_CEDED_Sliding_Scale_Commission_USD,
			U.SUMMABLE_Overrider_Commission,
			U.SUMMABLE_Overrider_Commission_USD,
			U.SUMMABLE_CEDED_Overrider_Commission,
			U.SUMMABLE_CEDED_Overrider_Commission_USD,
			U.SUMMABLE_Provisional_Commission,
			U.SUMMABLE_Provisional_Commission_USD,
			U.SUMMABLE_CEDED_Provisional_Commission,
			U.SUMMABLE_CEDED_Provisional_Commission_USD,
			U.SUMMABLE_Deferred_Commission,
			U.SUMMABLE_Deferred_Commission_USD,
			U.SUMMABLE_CEDED_Deferred_Commission,
			U.SUMMABLE_CEDED_Deferred_Commission_USD,
			U.SUMMABLE_int_funds_gross,
			U.SUMMABLE_int_funds_gross_USD,
			U.SUMMABLE_CEDED_int_funds_gross,
			U.SUMMABLE_CEDED_int_funds_gross_USD,
			U.SUMMABLE_int_funds_wth,
			U.SUMMABLE_int_funds_wth_USD,
			U.SUMMABLE_CEDED_int_funds_wth,
			U.SUMMABLE_CEDED_int_funds_wth_USD,
			U.SUMMABLE_fire_prevent_fund,
			U.SUMMABLE_fire_prevent_fund_USD,
			U.SUMMABLE_CEDED_fire_prevent_fund,
			U.SUMMABLE_CEDED_fire_prevent_fund_USD,
			U.SUMMABLE_xch_diff,
			U.SUMMABLE_xch_diff_USD,
			U.SUMMABLE_CEDED_xch_diff,
			U.SUMMABLE_CEDED_xch_diff_USD,

			U.SUMMABLE_NO_CLM_RBT,
			U.SUMMABLE_NO_CLM_RBT_USD,
			U.SUMMABLE_CEDED_NO_CLM_RBT,
			U.SUMMABLE_CEDED_NO_CLM_RBT_USD,
			U.SUMMABLE_funds_withheld_premium,
			U.SUMMABLE_funds_withheld_premium_USD,
			U.SUMMABLE_funds_released_premium,
			U.SUMMABLE_funds_released_premium_USD,
			U.SUMMABLE_funds_withheld_losses,
			U.SUMMABLE_funds_withheld_losses_USD,
--			U.SUMMABLE_funds_released_losses,
--			U.SUMMABLE_funds_released_losses_USD,
			U.SUMMABLE_deferred_withheld,
			U.SUMMABLE_deferred_withheld_USD,
			U.SUMMABLE_deferred_released,
			U.SUMMABLE_deferred_released_USD,
			U.SUMMABLE_CEDED_funds_withheld_premium,
			U.SUMMABLE_CEDED_funds_withheld_premium_USD,
			U.SUMMABLE_CEDED_funds_released_premium,
			U.SUMMABLE_CEDED_funds_released_premium_USD,
			U.SUMMABLE_CEDED_funds_withheld_losses,
			U.SUMMABLE_CEDED_funds_withheld_losses_USD,
--			U.SUMMABLE_CEDED_funds_released_losses,
--			U.SUMMABLE_CEDED_funds_released_losses_USD,
			U.SUMMABLE_CEDED_deferred_withheld,
			U.SUMMABLE_CEDED_deferred_withheld_USD,
			U.SUMMABLE_CEDED_deferred_released,
			U.SUMMABLE_CEDED_deferred_released_USD,
			iif(isnull(B.RPTCURR1_CD,'')<>'',U.SUMMABLE_UEPR_RPT_CURR1,0) SUMMABLE_UEPR_RPT_CURR1,
			iif(isnull(B.RPTCURR2_CD,'')<>'',U.SUMMABLE_UEPR_RPT_CURR2,0) SUMMABLE_UEPR_RPT_CURR2,
			iif(isnull(B.RPTCURR1_CD,'')<>'',U.SUMMABLE_DAC_RPT_CURR1,0) SUMMABLE_DAC_RPT_CURR1,
			iif(isnull(B.RPTCURR2_CD,'')<>'',U.SUMMABLE_DAC_RPT_CURR2,0) SUMMABLE_DAC_RPT_CURR2,

			U.CEDED_CONTRACT_NBR,
			B.MBU,
			B.L01,
			B.L02,
			B.L03,
			U.L04,
			NULL as l05,
			B.L06,
			B.l07,
			NULL as l08,
			NULL as l09,
			B.L10,
			B.GD1 +' ADJ' AS GD1,
			RPTCURR1 = CAST( iif (R.K1CURRENCY_CODE='USD',1, ROrig.ExchangeRate) * (1/NULLIF(RT1.ExchangeRate,0))  AS FLOAT),
			B.RPTCURR1_CD,
			RPTCURR2=  CAST( IIF (R.K1CURRENCY_CODE='USD',1, ROrig.ExchangeRate) * (1/NULLIF(RT2.ExchangeRate,0))  AS FLOAT),
			B.RPTCURR2_CD,
			B.RPT_OFF_NAME
			INTO #TOPSIDES
			 FROM B 
			INNER JOIN #underwriting_load U ON  B.reg_DATE > U.reg_date AND B.Contract_NBR=U.CONTRACT_NBR COLLATE DATABASE_DEFAULT AND B.lob_name=U.lob_name COLLATE DATABASE_DEFAULT
			LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE R ON U.TIRS_ORIG_CURR_CD  =R.TIRS_CURRENCY_CODE  AND R.K1PERIOD_OF_TIME =U.reg_date
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC Rorig where Rorig.ISOCode COLLATE DATABASE_DEFAULT=R.K1CURRENCY_CODE  AND Rorig.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' )) Rorig
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC RT1 where RT1.ISOCode COLLATE DATABASE_DEFAULT=B.RPTCURR1_CD   AND RT1.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' )) RT1
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC RT2 where RT2.ISOCode COLLATE DATABASE_DEFAULT=B.RPTCURR2_CD   AND RT2.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' )) RT2

			--WHERE  U.AdjustmentType='N/A'

			UNION ALL 
			SELECT 
			U.TREATY_NBR,
			U.UNDERWRITING_YEAR,
			U.CONTRACT_NBR,
			U.TIRS_ORIG_CURR_CD,
			U.TIRS_ORIG_CURR_NAME,
			U.lob_name,
			B.reg_date,
			U.reg_date AS Topside_Reg_Date,
			B.priorASLOB,
			B.priorCLMS_PROCSS_CLM_DEPT,
			B.priorICP_CEDED_FLG,
			U.TIRS_UW_ASSM_CEDED_NAME,
			-U.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES,
			-U.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD,
			-U.SUMMABLE_WRTN_PREM_No_Claims_Rebate,
			-U.SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD,
			-U.SUMMABLE_WRTN_PREM_Reinstatement_Premium,
			-U.SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD,
			-U.SUMMABLE_UEPR,
			-U.SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES,
			-U.SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD,
			-U.SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate,
			-U.SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD,
			-U.SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium,
			-U.SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD,
			-U.SUMMABLE_CEDED_UEPR,
			U.Blended_Rate,
			-U.SUMMABLE_UEPR_USD,
			-U.SUMMABLE_CEDED_UEPR_USD,
			-U.SUMMABLE_DAC_USD,
			-U.SUMMABLE_DAC,
			-U.SUMMABLE_CEDED_DAC_USD,
			-U.SUMMABLE_CEDED_DAC,
			U.Source,
		   '' AS MATCH_SOURCE_FLAG,
			IIF( ISNULL(NULLIF(U.AdjustmentType,'N/A'),'')='','',ISNULL(NULLIF(U.AdjustmentType,'N/A'),'')+' -') +  B.AdjustmentType +' '+  FORMAT( B.reg_DATE, 'MM/yy', 'en-US' ) + ' Minus from '+FORMAT( U.reg_DATE, 'MM/yy', 'en-US' ) AS AdjustmentType ,
			B.prioractuariallob,
			B.priorT2_CODE,
			B.priorT7_CODE,
			B.priorT8_CODE,
			B.priorT9_CODE,
			B.priorInsurerCode,
			-U.SUMMABLE_Brokerage,
			-U.SUMMABLE_Brokerage_USD,
			-U.SUMMABLE_Commission,
			-U.SUMMABLE_Commission_USD,
			-U.SUMMABLE_tax_nonrefund,
			-U.SUMMABLE_tax_nonrefund_USD,
			-U.SUMMABLE_tax_on_prem,
			-U.SUMMABLE_tax_on_prem_USD,
			-U.SUMMABLE_Tax_refund,
			-U.SUMMABLE_Tax_refund_USD,
			-U.SUMMABLE_CEDED_Brokerage,
			-U.SUMMABLE_CEDED_Brokerage_USD,
			-U.SUMMABLE_CEDED_Commission,
			-U.SUMMABLE_CEDED_Commission_USD,
			-U.SUMMABLE_CEDED_tax_nonrefund,
			-U.SUMMABLE_CEDED_tax_nonrefund_USD,
			-U.SUMMABLE_CEDED_tax_on_prem,
			-U.SUMMABLE_CEDED_tax_on_prem_USD,
			-U.SUMMABLE_CEDED_Tax_refund,
			-U.SUMMABLE_CEDED_Tax_refund_USD,
			'' AS Unmatched_Fields,
			--NULL,
			U.solvency_II_regulatory_key,
			-U.SUMMABLE_Profit_Commission_Paid,
			-U.SUMMABLE_Profit_Commission_Paid_USD,
			-U.SUMMABLE_CEDED_Profit_Commission_Paid,
			-U.SUMMABLE_CEDED_Profit_Commission_Paid_USD,
			-U.SUMMABLE_Sliding_Scale_Commission,
			-U.SUMMABLE_Sliding_Scale_Commission_USD,
			-U.SUMMABLE_CEDED_Sliding_Scale_Commission,
			-U.SUMMABLE_CEDED_Sliding_Scale_Commission_USD,
			-U.SUMMABLE_Overrider_Commission,
			-U.SUMMABLE_Overrider_Commission_USD,
			-U.SUMMABLE_CEDED_Overrider_Commission,
			-U.SUMMABLE_CEDED_Overrider_Commission_USD,
			-U.SUMMABLE_Provisional_Commission,
			-U.SUMMABLE_Provisional_Commission_USD,
			-U.SUMMABLE_CEDED_Provisional_Commission,
			-U.SUMMABLE_CEDED_Provisional_Commission_USD,
			-U.SUMMABLE_Deferred_Commission,
			-U.SUMMABLE_Deferred_Commission_USD,
			-U.SUMMABLE_CEDED_Deferred_Commission,
			-U.SUMMABLE_CEDED_Deferred_Commission_USD,
			-U.SUMMABLE_int_funds_gross,
			-U.SUMMABLE_int_funds_gross_USD,
			-U.SUMMABLE_CEDED_int_funds_gross,
			-U.SUMMABLE_CEDED_int_funds_gross_USD,
			-U.SUMMABLE_int_funds_wth,
			-U.SUMMABLE_int_funds_wth_USD,
			-U.SUMMABLE_CEDED_int_funds_wth,
			-U.SUMMABLE_CEDED_int_funds_wth_USD,
			-U.SUMMABLE_fire_prevent_fund,
			-U.SUMMABLE_fire_prevent_fund_USD,
			-U.SUMMABLE_CEDED_fire_prevent_fund,
			-U.SUMMABLE_CEDED_fire_prevent_fund_USD,
			-U.SUMMABLE_xch_diff,
			-U.SUMMABLE_xch_diff_USD,
			-U.SUMMABLE_CEDED_xch_diff,
			-U.SUMMABLE_CEDED_xch_diff_USD,
			-U.SUMMABLE_NO_CLM_RBT,
			-U.SUMMABLE_NO_CLM_RBT_USD,
			-U.SUMMABLE_CEDED_NO_CLM_RBT,
			-U.SUMMABLE_CEDED_NO_CLM_RBT_USD,
			-U.SUMMABLE_funds_withheld_premium,
			-U.SUMMABLE_funds_withheld_premium_USD,
			-U.SUMMABLE_funds_released_premium,
			-U.SUMMABLE_funds_released_premium_USD,
			-U.SUMMABLE_funds_withheld_losses,
			-U.SUMMABLE_funds_withheld_losses_USD,
--			-U.SUMMABLE_funds_released_losses,
--			-U.SUMMABLE_funds_released_losses_USD,
			-U.SUMMABLE_deferred_withheld,
			-U.SUMMABLE_deferred_withheld_USD,
			-U.SUMMABLE_deferred_released,
			-U.SUMMABLE_deferred_released_USD,
			-U.SUMMABLE_CEDED_funds_withheld_premium,
			-U.SUMMABLE_CEDED_funds_withheld_premium_USD,
			-U.SUMMABLE_CEDED_funds_released_premium,
			-U.SUMMABLE_CEDED_funds_released_premium_USD,
			-U.SUMMABLE_CEDED_funds_withheld_losses,
			-U.SUMMABLE_CEDED_funds_withheld_losses_USD,
--			-U.SUMMABLE_CEDED_funds_released_losses,
--			-U.SUMMABLE_CEDED_funds_released_losses_USD,
			-U.SUMMABLE_CEDED_deferred_withheld,
			-U.SUMMABLE_CEDED_deferred_withheld_USD,
			-U.SUMMABLE_CEDED_deferred_released,
			-U.SUMMABLE_CEDED_deferred_released_USD,
			iif(isnull(B.priorRPTCURR1_CD,'')<>'',-U.SUMMABLE_UEPR_RPT_CURR1,0) SUMMABLE_UEPR_RPT_CURR1,
			iif(isnull(B.priorRPTCURR2_CD,'')<>'',-U.SUMMABLE_UEPR_RPT_CURR2,0) SUMMABLE_UEPR_RPT_CURR2,
			iif(isnull(B.priorRPTCURR1_CD,'')<>'',-U.SUMMABLE_DAC_RPT_CURR1,0) SUMMABLE_DAC_RPT_CURR1,
			iif(isnull(B.priorRPTCURR2_CD,'')<>'',-U.SUMMABLE_DAC_RPT_CURR2,0) SUMMABLE_DAC_RPT_CURR2,
			U.CEDED_CONTRACT_NBR,
			B.priorMBU,
			B.priorL01,
			B.priorL02,
			B.priorL03,
			U.L04,
			NULL,
			B.priorL06,
			B.priorL07,
			NULL,
			NULL,
			B.priorL10,
			B.priorGD1 +' ADJ' AS priorGD1,
			RPTCURR1 = CAST( iif (R.K1CURRENCY_CODE='USD',1, ROrig.ExchangeRate) * (1/NULLIF(RT1.ExchangeRate,0))  AS FLOAT),
			B.priorRPTCURR1_CD,
			RPTCURR2=  CAST( IIF (R.K1CURRENCY_CODE='USD',1, ROrig.ExchangeRate) * (1/NULLIF(RT2.ExchangeRate,0))  AS FLOAT),
			B.priorRPTCURR2_CD,
			B.priorRPT_OFF_NAME
			 FROM B 
			INNER JOIN #underwriting_load U ON  B.reg_DATE > U.reg_date AND B.Contract_NBR=U.CONTRACT_NBR COLLATE DATABASE_DEFAULT AND B.lob_name=U.lob_name COLLATE DATABASE_DEFAULT
			LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE R ON U.TIRS_ORIG_CURR_CD  =R.TIRS_CURRENCY_CODE  AND R.K1PERIOD_OF_TIME =U.reg_date
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC Rorig where Rorig.ISOCode COLLATE DATABASE_DEFAULT=R.K1CURRENCY_CODE  AND Rorig.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' )) Rorig
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC RT1 where RT1.ISOCode COLLATE DATABASE_DEFAULT=B.priorRPTCURR1_CD   AND RT1.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' )) RT1
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC RT2 where RT2.ISOCode COLLATE DATABASE_DEFAULT=B.priorRPTCURR2_CD  AND RT2.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' )) RT2

		
		----WHERE  U.AdjustmentType='N/A'


		
		
		CREATE clustered INDEX PIndex
		ON #TOPSIDES (CONTRACT_NBR, UNDERWRITING_YEAR,TIRS_ORIG_CURR_CD, LOB_NAME,reg_date,AdjustmentType,TIRS_UW_ASSM_CEDED_NAME);




	
		INSERT INTO #underwriting_load (TREATY_NBR,UNDERWRITING_YEAR,ceded_contract_NBR,CONTRACT_NBR,TIRS_ORIG_CURR_CD,TIRS_ORIG_CURR_NAME,lob_name,reg_date,topside_reg_date,solvency_II_regulatory_key,aslob,TIRS_UW_ASSM_CEDED_NAME,SUMMABLE_WRTN_PREM_ALL_DOC_TYPES,SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD,SUMMABLE_WRTN_PREM_No_Claims_Rebate,SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD,SUMMABLE_WRTN_PREM_Reinstatement_Premium,SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD,SUMMABLE_UEPR,SUMMABLE_DAC,SUMMABLE_UEPR_USD,SUMMABLE_DAC_USD,SUMMABLE_Brokerage,SUMMABLE_Brokerage_USD,SUMMABLE_Commission,SUMMABLE_Commission_USD,SUMMABLE_tax_nonrefund,SUMMABLE_tax_nonrefund_USD,SUMMABLE_tax_on_prem,SUMMABLE_tax_on_prem_USD,SUMMABLE_Tax_refund,SUMMABLE_Tax_refund_USD,Summable_Profit_Commission_Paid,Summable_Profit_Commission_Paid_USD,Summable_Sliding_Scale_Commission,Summable_Sliding_Scale_Commission_USD,Summable_Overrider_Commission,Summable_Overrider_Commission_USD,Summable_Provisional_Commission,Summable_Provisional_Commission_USD,Summable_Deferred_Commission,Summable_Deferred_Commission_USD,SUMMABLE_int_funds_gross,SUMMABLE_int_funds_gross_USD,SUMMABLE_int_funds_wth,SUMMABLE_int_funds_wth_USD,SUMMABLE_fire_prevent_fund,SUMMABLE_fire_prevent_fund_USD,SUMMABLE_xch_diff,SUMMABLE_xch_diff_USD,SUMMABLE_NO_CLM_RBT,SUMMABLE_NO_CLM_RBT_USD,SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES,SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD,SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate,SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD,SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium,SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD,SUMMABLE_CEDED_UEPR,SUMMABLE_CEDED_DAC,SUMMABLE_CEDED_UEPR_USD,SUMMABLE_CEDED_DAC_USD,SUMMABLE_CEDED_Brokerage,SUMMABLE_CEDED_Brokerage_USD,SUMMABLE_CEDED_Commission,SUMMABLE_CEDED_Commission_USD,SUMMABLE_CEDED_tax_nonrefund,SUMMABLE_CEDED_tax_nonrefund_USD,SUMMABLE_CEDED_tax_on_prem,SUMMABLE_CEDED_tax_on_prem_USD,SUMMABLE_CEDED_Tax_refund,SUMMABLE_CEDED_Tax_refund_USD,SUMMABLE_CEDED_Profit_Commission_Paid,SUMMABLE_CEDED_Profit_Commission_Paid_USD,SUMMABLE_CEDED_Sliding_Scale_Commission,SUMMABLE_CEDED_Sliding_Scale_Commission_USD,SUMMABLE_CEDED_Overrider_Commission,SUMMABLE_CEDED_Overrider_Commission_USD,SUMMABLE_CEDED_Provisional_Commission,SUMMABLE_CEDED_Provisional_Commission_USD,SUMMABLE_CEDED_Deferred_Commission,SUMMABLE_CEDED_Deferred_Commission_USD,SUMMABLE_CEDED_int_funds_gross,SUMMABLE_CEDED_int_funds_gross_USD,SUMMABLE_CEDED_int_funds_wth,SUMMABLE_CEDED_int_funds_wth_USD,SUMMABLE_CEDED_fire_prevent_fund,SUMMABLE_CEDED_fire_prevent_fund_USD,SUMMABLE_CEDED_xch_diff,SUMMABLE_CEDED_xch_diff_USD,SUMMABLE_CEDED_NO_CLM_RBT, SUMMABLE_CEDED_NO_CLM_RBT_USD,Blended_Rate,Source,AdjustmentType,financial_lob,T7_CODE,T8_code,T9_CODE,InsurerCode,CLMS_PROCSS_CLM_DEPT,ICP_CEDED_FLG,RPT_OFF_NAME,ActuarialLob,MBU,L01,L02,l04,L03,L06,L07,L10,GD1,RPTCURR1_CD,RPTCURR2_CD,RPTCURR1,RPTCURR2,SUMMABLE_UEPR_RPT_CURR1,SUMMABLE_UEPR_RPT_CURR2,SUMMABLE_DAC_RPT_CURR1,SUMMABLE_DAC_RPT_CURR2,SUMMABLE_funds_withheld_premium, SUMMABLE_funds_withheld_premium_USD, SUMMABLE_funds_released_premium, SUMMABLE_funds_released_premium_USD, SUMMABLE_funds_withheld_losses, SUMMABLE_funds_withheld_losses_USD, /*SUMMABLE_funds_released_losses, SUMMABLE_funds_released_losses_USD,*/ SUMMABLE_deferred_withheld, SUMMABLE_deferred_withheld_USD, SUMMABLE_deferred_released, SUMMABLE_deferred_released_USD  ) 
		SELECT							TREATY_NBR,UNDERWRITING_YEAR,ceded_contract_NBR,CONTRACT_NBR,TIRS_ORIG_CURR_CD,TIRS_ORIG_CURR_NAME,lob_name,reg_date,topside_reg_date,solvency_II_regulatory_key,aslob,TIRS_UW_ASSM_CEDED_NAME,SUMMABLE_WRTN_PREM_ALL_DOC_TYPES,SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD,SUMMABLE_WRTN_PREM_No_Claims_Rebate,SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD,SUMMABLE_WRTN_PREM_Reinstatement_Premium,SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD,SUMMABLE_UEPR,SUMMABLE_DAC,SUMMABLE_UEPR_USD,SUMMABLE_DAC_USD,SUMMABLE_Brokerage,SUMMABLE_Brokerage_USD,SUMMABLE_Commission,SUMMABLE_Commission_USD,SUMMABLE_tax_nonrefund,SUMMABLE_tax_nonrefund_USD,SUMMABLE_tax_on_prem,SUMMABLE_tax_on_prem_USD,SUMMABLE_Tax_refund,SUMMABLE_Tax_refund_USD,Summable_Profit_Commission_Paid,Summable_Profit_Commission_Paid_USD,Summable_Sliding_Scale_Commission,Summable_Sliding_Scale_Commission_USD,Summable_Overrider_Commission,Summable_Overrider_Commission_USD,Summable_Provisional_Commission,Summable_Provisional_Commission_USD,Summable_Deferred_Commission,Summable_Deferred_Commission_USD,SUMMABLE_int_funds_gross,SUMMABLE_int_funds_gross_USD,SUMMABLE_int_funds_wth,SUMMABLE_int_funds_wth_USD,SUMMABLE_fire_prevent_fund,SUMMABLE_fire_prevent_fund_USD,SUMMABLE_xch_diff,SUMMABLE_xch_diff_USD,SUMMABLE_NO_CLM_RBT,SUMMABLE_NO_CLM_RBT_USD,SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES,SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD,SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate,SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD,SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium,SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD,SUMMABLE_CEDED_UEPR,SUMMABLE_CEDED_DAC,SUMMABLE_CEDED_UEPR_USD,SUMMABLE_CEDED_DAC_USD,SUMMABLE_CEDED_Brokerage,SUMMABLE_CEDED_Brokerage_USD,SUMMABLE_CEDED_Commission,SUMMABLE_CEDED_Commission_USD,SUMMABLE_CEDED_tax_nonrefund,SUMMABLE_CEDED_tax_nonrefund_USD,SUMMABLE_CEDED_tax_on_prem,SUMMABLE_CEDED_tax_on_prem_USD,SUMMABLE_CEDED_Tax_refund,SUMMABLE_CEDED_Tax_refund_USD,SUMMABLE_CEDED_Profit_Commission_Paid,SUMMABLE_CEDED_Profit_Commission_Paid_USD,SUMMABLE_CEDED_Sliding_Scale_Commission,SUMMABLE_CEDED_Sliding_Scale_Commission_USD,SUMMABLE_CEDED_Overrider_Commission,SUMMABLE_CEDED_Overrider_Commission_USD,SUMMABLE_CEDED_Provisional_Commission,SUMMABLE_CEDED_Provisional_Commission_USD,SUMMABLE_CEDED_Deferred_Commission,SUMMABLE_CEDED_Deferred_Commission_USD,SUMMABLE_CEDED_int_funds_gross,SUMMABLE_CEDED_int_funds_gross_USD,SUMMABLE_CEDED_int_funds_wth,SUMMABLE_CEDED_int_funds_wth_USD,SUMMABLE_CEDED_fire_prevent_fund,SUMMABLE_CEDED_fire_prevent_fund_USD,SUMMABLE_CEDED_xch_diff,SUMMABLE_CEDED_xch_diff_USD,SUMMABLE_CEDED_NO_CLM_RBT, SUMMABLE_CEDED_NO_CLM_RBT_USD,Blended_Rate,Source,AdjustmentType,T2_CODE      ,T7_CODE,T8_code,T9_CODE,InsurerCode,CLMS_PROCSS_CLM_DEPT,ICP_CEDED_FLG,RPT_OFF_NAME,ActuarialLob,MBU,L01,L02,l04,L03,L06,L07,L10,GD1,RPTCURR1_CD,RPTCURR2_CD,RPTCURR1,RPTCURR2,SUMMABLE_UEPR_RPT_CURR1,SUMMABLE_UEPR_RPT_CURR2,SUMMABLE_DAC_RPT_CURR1,SUMMABLE_DAC_RPT_CURR2,SUMMABLE_funds_withheld_premium, SUMMABLE_funds_withheld_premium_USD, SUMMABLE_funds_released_premium, SUMMABLE_funds_released_premium_USD, SUMMABLE_funds_withheld_losses, SUMMABLE_funds_withheld_losses_USD, /*SUMMABLE_funds_released_losses, SUMMABLE_funds_released_losses_USD,*/ SUMMABLE_deferred_withheld, SUMMABLE_deferred_withheld_USD, SUMMABLE_deferred_released, SUMMABLE_deferred_released_USD
		FROM #TOPSIDES;
		
		-- data cleanup
		update #underwriting_load
		SET FINANCIAL_LOB='INRI', ActuarialLob='Singapore RI - Property Per Risk', l03='RPR0102'
		WHERE CONTRACT_NBR='151832013'
		AND reg_date <'3/1/2014'
		AND AdjustmentType <> 'topside plus'
		and (FINANCIAL_LOB <> 'INRI' OR l03 <>'RPR0102')

		
		UPDATE #underwriting_load SET SUMMABLE_UEPR_USD=SUMMABLE_UEPR WHERE TIRS_ORIG_CURR_CD='001' AND  SUMMABLE_UEPR_USD <> SUMMABLE_UEPR
	


		-- RPT CURRENCY UEPR CHANGE


		;with a AS (
		SELECT 
		 [CONTRACT_NBR] ,
		[UNDERWRITING_YEAR] ,
		[TIRS_ORIG_CURR_CD] ,
		TIRS_ORIG_CURR_NAME,
		[lob_name] ,
		[reg_date] ,
		[TIRS_UW_ASSM_CEDED_NAME] ,
		[AdjustmentType],
		l02,l03,l06,l07,L10,RPTCURR1,
		RPTCURR1_CD,
		RPTCURR2_CD,
		topside_reg_date,
		SUMMABLE_UEPR,
		SUMMABLE_UEPR_USD,
		l01,
		SUMMABLE_WRTN_PREM_ALL_DOC_TYPES,
		SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD,
		SUMMABLE_UEPR_RPT_CURR1,
		SUMMABLE_UEPR_RPT_CURR2,
		SUMMABLE_DAC_RPT_CURR1,
		SUMMABLE_DAC_RPT_CURR2,
		ISNULL(SUM(SUMMABLE_WRTN_PREM_ALL_DOC_TYPES * RPTCURR1) OVER (PARTITION BY lob_name, l01, CONTRACT_NBR,TIRS_ORIG_CURR_CD,TIRS_UW_ASSM_CEDED_NAME,l02,l03,l06,l07,l10	ORDER BY reg_date, topside_reg_Date ),0) AS WP_RT_RPT_CUR1,
		ISNULL(SUM(SUMMABLE_WRTN_PREM_ALL_DOC_TYPES * RPTCURR2) OVER (PARTITION by lob_name, l01, CONTRACT_NBR,TIRS_ORIG_CURR_CD,TIRS_UW_ASSM_CEDED_NAME,l02,l03,l06,l07,l10    order by reg_date, topside_reg_Date ),0) AS WP_RT_RPT_CUR2,
		
		ISNULL(SUM((ISNULL(SUMMABLE_Brokerage,0)+ISNULL(SUMMABLE_tax_nonrefund,0)+ISNULL(SUMMABLE_tax_on_prem,0)+ISNULL([SUMMABLE_fire_prevent_fund],0)+ISNULL([SUMMABLE_xch_diff],0)+ISNULL(SUMMABLE_Commission,0)+ISNULL( SUMMABLE_Sliding_Scale_Commission,0)+ISNULL( SUMMABLE_Overrider_Commission,0)+ISNULL( SUMMABLE_Overrider_Commission,0)+ISNULL( SUMMABLE_Provisional_Commission,0)+ISNULL( SUMMABLE_Deferred_Commission,0))  * RPTCURR1) OVER (PARTITION BY lob_name, l01, CONTRACT_NBR,TIRS_ORIG_CURR_CD,TIRS_UW_ASSM_CEDED_NAME,l02,l03,l06,l07,l10 ORDER BY  reg_date, topside_reg_Date ),0) AS COMM_RT_RPT_CUR1,
		ISNULL(SUM((ISNULL(SUMMABLE_Brokerage,0)+ISNULL(SUMMABLE_tax_nonrefund,0)+ISNULL(SUMMABLE_tax_on_prem,0)+ISNULL([SUMMABLE_fire_prevent_fund],0)+ISNULL([SUMMABLE_xch_diff],0)+ISNULL(SUMMABLE_Commission,0)+ISNULL( SUMMABLE_Sliding_Scale_Commission,0)+ISNULL( SUMMABLE_Overrider_Commission,0)+ISNULL( SUMMABLE_Overrider_Commission,0)+ISNULL( SUMMABLE_Provisional_Commission,0)+ISNULL( SUMMABLE_Deferred_Commission,0))  * RPTCURR2) OVER (PARTITION BY lob_name, l01, CONTRACT_NBR,TIRS_ORIG_CURR_CD,TIRS_UW_ASSM_CEDED_NAME,l02,l03,l06,l07,l10 ORDER BY  reg_date, topside_reg_Date ),0) AS COMM_RT_RPT_CUR2,
					
		
		ISNULL( 
			cast(sum( CAST(SUMMABLE_UEPR  AS FLOAT)) OVER (PARTITION BY lob_name, l01, CONTRACT_NBR,TIRS_ORIG_CURR_CD,TIRS_UW_ASSM_CEDED_NAME,l02,l03,l06,l07,l10 order by  reg_date, topside_reg_Date ) as float)
					/ 
			cast(NULLIF(SUM(NULLIF( CAST(SUMMABLE_WRTN_PREM_ALL_DOC_TYPES AS FLOAT),0))OVER (PARTITION  BY lob_name, l01, CONTRACT_NBR,TIRS_ORIG_CURR_CD,TIRS_UW_ASSM_CEDED_NAME,l02,l03,l06,l07,l10  order by  reg_date, topside_reg_Date ),0) as float)
		,0)  AS UEPR_RT_RATE

		,ISNULL( 
			SUM( CAST(SUMMABLE_DAC  AS FLOAT)) OVER (PARTITION BY lob_name, l01, CONTRACT_NBR,TIRS_ORIG_CURR_CD,TIRS_UW_ASSM_CEDED_NAME,l02,l03,l06,l07,l10 order by  reg_date, topside_reg_Date ) 
		
			/ 
			NULLIF(SUM(NULLIF( CAST( ISNULL(SUMMABLE_Brokerage,0)+ISNULL(SUMMABLE_tax_nonrefund,0)+  ISNULL(SUMMABLE_tax_on_prem,0)+  ISNULL([SUMMABLE_fire_prevent_fund],0)+ISNULL([SUMMABLE_xch_diff],0)+ISNULL(SUMMABLE_Commission,0)+ISNULL( SUMMABLE_Sliding_Scale_Commission,0)+ISNULL( SUMMABLE_Overrider_Commission,0)+ISNULL( SUMMABLE_Overrider_Commission,0)+ISNULL( SUMMABLE_Provisional_Commission,0)+ISNULL( SUMMABLE_Deferred_Commission,0) AS FLOAT),0))OVER (PARTITION  by lob_name, l01, CONTRACT_NBR,TIRS_ORIG_CURR_CD,TIRS_UW_ASSM_CEDED_NAME,l02,l03,l06,L07,l10  ORDER by  reg_date, topside_reg_Date ),0)
		,0)  AS DAC_RT_RATE
		
		 FROM #underwriting_load
		 where 1=1
		 and RPTCURR1_CD <> ''
	)


	,b AS (
	select
	[CONTRACT_NBR] ,
	[UNDERWRITING_YEAR] ,
	[TIRS_ORIG_CURR_CD] ,
	a.TIRS_ORIG_CURR_NAME,
	[lob_name] ,
	[reg_date] ,
	[TIRS_UW_ASSM_CEDED_NAME] ,
	a.l01,l02,l03,l06,L07,L10,RPTCURR1,
	a.RPTCURR1_CD,
	a.AdjustmentType,
	a.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES,
	a.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD,
	a.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES *RPTCURR1 as  WP_RPT,
			SUMMABLE_UEPR,
		SUMMABLE_UEPR_USD,
		WP_RT_RPT_CUR1,
		a.UEPR_RT_RATE,
		a.topside_reg_date,
	 SUMMABLE_UEPR_RPT_CURR1_NEW=	ISNULL((a.WP_RT_RPT_CUR1 * a.UEPR_RT_RATE) - (ISNULL(LAG(a.WP_RT_RPT_CUR1 * UEPR_RT_RATE) OVER(PARTITION BY lob_name, l01, CONTRACT_NBR,TIRS_ORIG_CURR_CD,TIRS_UW_ASSM_CEDED_NAME,l02,l03,l06,l07,l10 ORDER BY reg_date, topside_reg_date ),0)),0),
	 SUMMABLE_UEPR_RPT_CURR2_NEW=	ISNULL((a.WP_RT_RPT_CUR2 * a.UEPR_RT_RATE) - (ISNULL(LAG(a.WP_RT_RPT_CUR2 * UEPR_RT_RATE) OVER(PARTITION BY lob_name, l01, CONTRACT_NBR,TIRS_ORIG_CURR_CD,TIRS_UW_ASSM_CEDED_NAME,l02,l03,l06,l07,l10  ORDER BY reg_date, topside_reg_date ),0)),0),
	
	 SUMMABLE_DAC_RPT_CURR1_NEW=	ISNULL((a.COMM_RT_RPT_CUR1 * a.DAC_RT_RATE) - (ISNULL(LAG(a.COMM_RT_RPT_CUR1 * DAC_RT_RATE) OVER(PARTITION BY lob_name, l01, CONTRACT_NBR,TIRS_ORIG_CURR_CD,TIRS_UW_ASSM_CEDED_NAME,l02,l03,l06,l07,l10   ORDER BY reg_date, topside_reg_date ),0)),0),
	 SUMMABLE_DAC_RPT_CURR2_NEW=	ISNULL((a.COMM_RT_RPT_CUR2 * a.DAC_RT_RATE) - (ISNULL(LAG(a.COMM_RT_RPT_CUR2 * DAC_RT_RATE) OVER(PARTITION BY lob_name, l01, CONTRACT_NBR,TIRS_ORIG_CURR_CD,TIRS_UW_ASSM_CEDED_NAME,l02,l03,l06,l07,l10   ORDER BY reg_date, topside_reg_date ),0)),0)
	
	 FROM a

	 )
	 
	update U
	  SET  	SUMMABLE_UEPR_RPT_CURR1=SUMMABLE_UEPR_RPT_CURR1_NEW,
	    	SUMMABLE_UEPR_RPT_CURR2=SUMMABLE_UEPR_RPT_CURR2_NEW,
	    	SUMMABLE_DAC_RPT_CURR1=SUMMABLE_DAC_RPT_CURR1_NEW,
	    	SUMMABLE_DAC_RPT_CURR2=SUMMABLE_DAC_RPT_CURR2_NEW
		FROM  #underwriting_load U 
	INNER JOIN B ON 
	 B.[CONTRACT_NBR] =U.[CONTRACT_NBR] AND 
	 B.[UNDERWRITING_YEAR]  =U.[UNDERWRITING_YEAR] AND 
	 B.[TIRS_ORIG_CURR_CD] =U. [TIRS_ORIG_CURR_CD] AND 
	 B.[lob_name]  =U.[lob_name] AND 
	 B.[reg_date]  =U.[reg_date] AND 
	 B.[TIRS_UW_ASSM_CEDED_NAME]  =U.[TIRS_UW_ASSM_CEDED_NAME] AND 
	 B.[AdjustmentType] =U.[AdjustmentType]


		INSERT INTO #underwriting_load (TREATY_NBR,UNDERWRITING_YEAR,ceded_contract_NBR,CONTRACT_NBR,TIRS_ORIG_CURR_CD,TIRS_ORIG_CURR_NAME,lob_name,reg_date,topside_reg_date , solvency_II_regulatory_key,aslob,TIRS_UW_ASSM_CEDED_NAME,SUMMABLE_WRTN_PREM_ALL_DOC_TYPES,SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD,SUMMABLE_WRTN_PREM_No_Claims_Rebate,SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD,SUMMABLE_WRTN_PREM_Reinstatement_Premium,SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD,SUMMABLE_UEPR,SUMMABLE_DAC,SUMMABLE_UEPR_USD,SUMMABLE_DAC_USD,SUMMABLE_Brokerage,SUMMABLE_Brokerage_USD,SUMMABLE_Commission,SUMMABLE_Commission_USD,SUMMABLE_tax_nonrefund,SUMMABLE_tax_nonrefund_USD,SUMMABLE_tax_on_prem,SUMMABLE_tax_on_prem_USD,SUMMABLE_Tax_refund,SUMMABLE_Tax_refund_USD,Summable_Profit_Commission_Paid,Summable_Profit_Commission_Paid_USD,Summable_Sliding_Scale_Commission,Summable_Sliding_Scale_Commission_USD,Summable_Overrider_Commission,Summable_Overrider_Commission_USD,Summable_Provisional_Commission,Summable_Provisional_Commission_USD,Summable_Deferred_Commission,Summable_Deferred_Commission_USD,SUMMABLE_int_funds_gross,SUMMABLE_int_funds_gross_USD,SUMMABLE_int_funds_wth,SUMMABLE_int_funds_wth_USD,SUMMABLE_fire_prevent_fund,SUMMABLE_fire_prevent_fund_USD,SUMMABLE_xch_diff,SUMMABLE_xch_diff_USD,SUMMABLE_NO_CLM_RBT,SUMMABLE_NO_CLM_RBT_USD,SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES,SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD,SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate,SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD,SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium,SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD,SUMMABLE_CEDED_UEPR,SUMMABLE_CEDED_DAC,SUMMABLE_CEDED_UEPR_USD,SUMMABLE_CEDED_DAC_USD,SUMMABLE_CEDED_Brokerage,SUMMABLE_CEDED_Brokerage_USD,SUMMABLE_CEDED_Commission,SUMMABLE_CEDED_Commission_USD,SUMMABLE_CEDED_tax_nonrefund,SUMMABLE_CEDED_tax_nonrefund_USD,SUMMABLE_CEDED_tax_on_prem,SUMMABLE_CEDED_tax_on_prem_USD,SUMMABLE_CEDED_Tax_refund,SUMMABLE_CEDED_Tax_refund_USD,SUMMABLE_CEDED_Profit_Commission_Paid,SUMMABLE_CEDED_Profit_Commission_Paid_USD,SUMMABLE_CEDED_Sliding_Scale_Commission,SUMMABLE_CEDED_Sliding_Scale_Commission_USD,SUMMABLE_CEDED_Overrider_Commission,SUMMABLE_CEDED_Overrider_Commission_USD,SUMMABLE_CEDED_Provisional_Commission,SUMMABLE_CEDED_Provisional_Commission_USD,SUMMABLE_CEDED_Deferred_Commission,SUMMABLE_CEDED_Deferred_Commission_USD,SUMMABLE_CEDED_int_funds_gross,SUMMABLE_CEDED_int_funds_gross_USD,SUMMABLE_CEDED_int_funds_wth,SUMMABLE_CEDED_int_funds_wth_USD,SUMMABLE_CEDED_fire_prevent_fund,SUMMABLE_CEDED_fire_prevent_fund_USD,SUMMABLE_CEDED_xch_diff,SUMMABLE_CEDED_xch_diff_USD,SUMMABLE_CEDED_NO_CLM_RBT, SUMMABLE_CEDED_NO_CLM_RBT_USD,Blended_Rate,Source,AdjustmentType,financial_lob,T7_CODE,T8_code,T9_CODE,InsurerCode,CLMS_PROCSS_CLM_DEPT,ICP_CEDED_FLG,RPT_OFF_NAME,ActuarialLob,MBU,L01,L02,l04,L03,L06,L07,L10,GD1,RPTCURR1_CD,RPTCURR2_CD,RPTCURR1,RPTCURR2,SUMMABLE_UEPR_RPT_CURR1,SUMMABLE_UEPR_RPT_CURR2,SUMMABLE_DAC_RPT_CURR1,SUMMABLE_DAC_RPT_CURR2,SUMMABLE_funds_withheld_premium, SUMMABLE_funds_withheld_premium_USD, SUMMABLE_funds_released_premium, SUMMABLE_funds_released_premium_USD, SUMMABLE_funds_withheld_losses, SUMMABLE_funds_withheld_losses_USD, /*SUMMABLE_funds_released_losses, SUMMABLE_funds_released_losses_USD,*/ SUMMABLE_deferred_withheld, SUMMABLE_deferred_withheld_USD, SUMMABLE_deferred_released, SUMMABLE_deferred_released_USD ) 
		SELECT							TREATY_NBR,UNDERWRITING_YEAR,ceded_contract_NBR,CONTRACT_NBR,TIRS_ORIG_CURR_CD,TIRS_ORIG_CURR_NAME,lob_name,reg_date,topside_reg_date,  solvency_II_regulatory_key,aslob,TIRS_UW_ASSM_CEDED_NAME,SUMMABLE_WRTN_PREM_ALL_DOC_TYPES,SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD,SUMMABLE_WRTN_PREM_No_Claims_Rebate,SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD,SUMMABLE_WRTN_PREM_Reinstatement_Premium,SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD,SUMMABLE_UEPR,SUMMABLE_DAC,SUMMABLE_UEPR_USD,SUMMABLE_DAC_USD,SUMMABLE_Brokerage,SUMMABLE_Brokerage_USD,SUMMABLE_Commission,SUMMABLE_Commission_USD,SUMMABLE_tax_nonrefund,SUMMABLE_tax_nonrefund_USD,SUMMABLE_tax_on_prem,SUMMABLE_tax_on_prem_USD,SUMMABLE_Tax_refund,SUMMABLE_Tax_refund_USD,Summable_Profit_Commission_Paid,Summable_Profit_Commission_Paid_USD,Summable_Sliding_Scale_Commission,Summable_Sliding_Scale_Commission_USD,Summable_Overrider_Commission,Summable_Overrider_Commission_USD,Summable_Provisional_Commission,Summable_Provisional_Commission_USD,Summable_Deferred_Commission,Summable_Deferred_Commission_USD,SUMMABLE_int_funds_gross,SUMMABLE_int_funds_gross_USD,SUMMABLE_int_funds_wth,SUMMABLE_int_funds_wth_USD,SUMMABLE_fire_prevent_fund,SUMMABLE_fire_prevent_fund_USD,SUMMABLE_xch_diff,SUMMABLE_xch_diff_USD,SUMMABLE_NO_CLM_RBT,SUMMABLE_NO_CLM_RBT_USD,SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES,SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD,SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate,SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD,SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium,SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD,SUMMABLE_CEDED_UEPR,SUMMABLE_CEDED_DAC,SUMMABLE_CEDED_UEPR_USD,SUMMABLE_CEDED_DAC_USD,SUMMABLE_CEDED_Brokerage,SUMMABLE_CEDED_Brokerage_USD,SUMMABLE_CEDED_Commission,SUMMABLE_CEDED_Commission_USD,SUMMABLE_CEDED_tax_nonrefund,SUMMABLE_CEDED_tax_nonrefund_USD,SUMMABLE_CEDED_tax_on_prem,SUMMABLE_CEDED_tax_on_prem_USD,SUMMABLE_CEDED_Tax_refund,SUMMABLE_CEDED_Tax_refund_USD,SUMMABLE_CEDED_Profit_Commission_Paid,SUMMABLE_CEDED_Profit_Commission_Paid_USD,SUMMABLE_CEDED_Sliding_Scale_Commission,SUMMABLE_CEDED_Sliding_Scale_Commission_USD,SUMMABLE_CEDED_Overrider_Commission,SUMMABLE_CEDED_Overrider_Commission_USD,SUMMABLE_CEDED_Provisional_Commission,SUMMABLE_CEDED_Provisional_Commission_USD,SUMMABLE_CEDED_Deferred_Commission,SUMMABLE_CEDED_Deferred_Commission_USD,SUMMABLE_CEDED_int_funds_gross,SUMMABLE_CEDED_int_funds_gross_USD,SUMMABLE_CEDED_int_funds_wth,SUMMABLE_CEDED_int_funds_wth_USD,SUMMABLE_CEDED_fire_prevent_fund,SUMMABLE_CEDED_fire_prevent_fund_USD,SUMMABLE_CEDED_xch_diff,SUMMABLE_CEDED_xch_diff_USD,SUMMABLE_CEDED_NO_CLM_RBT, SUMMABLE_CEDED_NO_CLM_RBT_USD,Blended_Rate,Source,AdjustmentType,financial_lob,T7_CODE,T8_code,T9_CODE,InsurerCode,CLMS_PROCSS_CLM_DEPT,ICP_CEDED_FLG,RPT_OFC_NM  ,ActuarialLob,MBU,L01,L02,l04,L03,L06,L07,L10,GD1,RPTCURR1_CD,RPTCURR2_CD,RPTCURR1,RPTCURR2,SUMMABLE_UEPR_RPT_CURR1,SUMMABLE_UEPR_RPT_CURR2,SUMMABLE_DAC_RPT_CURR1,SUMMABLE_DAC_RPT_CURR2,SUMMABLE_funds_withheld_premium, SUMMABLE_funds_withheld_premium_USD, SUMMABLE_funds_released_premium, SUMMABLE_funds_released_premium_USD, SUMMABLE_funds_withheld_losses, SUMMABLE_funds_withheld_losses_USD, /*SUMMABLE_funds_released_losses, SUMMABLE_funds_released_losses_USD,*/ SUMMABLE_deferred_withheld, SUMMABLE_deferred_withheld_USD, SUMMABLE_deferred_released, SUMMABLE_deferred_released_USD
		FROM EDW_PREPROD..RS_TIRS_UNDERWRITING_TOPSIDE;

		--Reset fields to compare older Reg Dates
		UPDATE EDW_PREPROD.[dbo].[RS_TIRS_UNDERWRITING_OLD] set [MATCH_SOURCE_FLAG]=1, [unmatched_fields]=''

		MERGE  EDW_PREPROD.[dbo].[RS_TIRS_UNDERWRITING_OLD] as T
		using #underwriting_load as S
		on (
		T.contract_NBR	collate database_default	=	S.contract_NBR		and 
		T.TIRS_ORIG_CURR_CD =	S.TIRS_ORIG_CURR_CD AND
        T.UNDERWRITING_YEAR	=	S.UNDERWRITING_YEAR AND 
		T.lob_name			=	S.lob_name			and
		T.reg_date			=	S.reg_date			and 
		T.AdjustmentType	=	S.AdjustmentType	and
		T.TIRS_UW_ASSM_CEDED_NAME = S.[TIRS_UW_ASSM_CEDED_NAME] collate database_default 
	
		)
		WHEN MATCHED 
		and 
		( 	    isnull(T.[aslob],'')											<> isnull(S.[aslob],'')
			OR	isnull(T.ceded_contract_NBR,'')									<> isnull(S.ceded_contract_NBR,'')	
			OR  isnull(T.Financial_LOB,'')										<> isnull(S.Financial_LOB,'')
			OR  isnull(T.t7_code,'')											<> isnull(S.T7_Code,'')
			OR  isnull(T.t8_code,'')											<> isnull(S.T8_Code,'')
			OR  isnull(T.t9_code,'')											<> isnull(S.T9_code,'')
			OR  isnull(T.[TIRS_ORIG_CURR_NAME],'')								<> isnull(S.[TIRS_ORIG_CURR_NAME],'')
			OR  isnull(T.InsurerCode,'')										<> isnull(S.InsurerCode,'')
			OR  isnull(T.RPT_OFC_NM,'')											<> isnull(S.RPT_OFF_NAME,'')
			OR  isnull(T.actuariallob,'')										<> isnull(S.actuariallob,'')
			OR  isnull(T.[MBU],'')												<> isnull(S.[MBU],'')
			OR  isnull(T.[L01],'')												<> isnull(S.[L01],'')
			OR  isnull(T.[L02],'')												<> isnull(S.[L02],'')
			OR  isnull(T.[L03],'')												<> isnull(S.[L03],'')
			OR  isnull(T.[L04],'')												<> isnull(S.[L04],'')	
			OR  isnull(T.[L06],'')												<> isnull(S.[L06],'')
			OR  isnull(T.[L07],'')												<> isnull(S.[L07],'')
			OR  isnull(T.[L10],'')												<> isnull(S.[L10],'')
			OR  isnull(T.[GD1],'')												<> isnull(S.[GD1],'')
			OR  isnull(T.[RPTCURR1_CD],'')										<> isnull(S.[RPTCURR1_CD],'')
			OR  isnull(T.[RPTCURR2_CD],'')										<> isnull(S.[RPTCURR2_CD],'')	

			OR  isnull( CAST(T.RPTCURR1  AS numeric(9,6)),0)					<> isnull( CAST(S.RPTCURR1  AS numeric(9,6)),0)	
			OR  isnull( CAST(T.RPTCURR2  AS numeric(9,6)),0)					<> isnull( CAST(S.RPTCURR2  AS numeric(9,6)),0)	

			OR	isnull(T.solvency_II_regulatory_key,0)							<> isnull(S.solvency_II_regulatory_key,0)
			OR  isnull(T.[CLMS_PROCSS_CLM_DEPT],'')								<> isnull(S.[CLMS_PROCSS_CLM_DEPT] ,'')	
			OR  isnull(T.ICP_CEDED_FLG,'')										<> isnull(S.ICP_CEDED_FLG ,'')	

			OR  isnull(T.topside_reg_date,'')									<> isnull(S.topside_reg_date ,'')	
			
			--OR  isnull(T.[TIRS_UW_ASSM_CEDED_NAME],'')							<> isnull(S.[TIRS_UW_ASSM_CEDED_NAME],'')
			OR  isnull(T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0)					<> isnull(S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0)	
			OR  isnull(T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0)				<> isnull(S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0)	
			OR  isnull(T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate],0)				<> isnull(S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate],0)	
			OR  isnull(T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD],0)			<> isnull(S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD],0)	
			OR  isnull(T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium],0)			<> isnull(S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium],0)	
			OR  isnull(T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD],0)		<> isnull(S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD],0)
			OR  isnull(T.[SUMMABLE_UEPR],0)										<> isnull(S.[SUMMABLE_UEPR],0)
			OR  isnull(T.[SUMMABLE_DAC],0)										<> isnull(S.[SUMMABLE_DAC],0)

			OR  isnull(T.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES],0)			<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES],0)
			OR  isnull(T.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD],0)		<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD],0)
			OR  isnull(T.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate],0)			<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate],0)	
			OR  isnull(T.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD],0)		<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD],0)
			OR  isnull(T.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium],0)	<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium],0)
			OR  isnull(T.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD],0)<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD],0)
			OR  isnull(T.[SUMMABLE_CEDED_UEPR],0)								<> isnull(S.[SUMMABLE_CEDED_UEPR],0)
			OR  isnull(T.[SUMMABLE_CEDED_DAC],0)								<> isnull(S.[SUMMABLE_CEDED_DAC],0)	
			OR  isnull(T.[Blended_Rate],0)										<> isnull(S.[Blended_Rate],0)	
			OR  isnull(T.[SUMMABLE_UEPR_USD],0)									<> isnull(S.[SUMMABLE_UEPR_USD],0)
			OR  isnull(T.[SUMMABLE_CEDED_UEPR_USD],0)							<> isnull(S.[SUMMABLE_CEDED_UEPR_USD],0)

			OR  isnull(T.[SUMMABLE_UEPR_RPT_CURR1],0)							<> isnull(S.[SUMMABLE_UEPR_RPT_CURR1],0)
			OR  isnull(T.[SUMMABLE_UEPR_RPT_CURR2],0)							<> isnull(S.[SUMMABLE_UEPR_RPT_CURR2],0)
			OR  isnull(T.[SUMMABLE_DAC_RPT_CURR1],0)							<> isnull(S.[SUMMABLE_DAC_RPT_CURR1],0)
			OR  isnull(T.[SUMMABLE_DAC_RPT_CURR2],0)							<> isnull(S.[SUMMABLE_DAC_RPT_CURR2],0)

			OR  isnull(T.[SUMMABLE_DAC_USD],0)									<> isnull(S.[SUMMABLE_DAC_USD],0)		
			OR  isnull(T.[SUMMABLE_CEDED_DAC_USD],0)							<> isnull(S.[SUMMABLE_CEDED_DAC_USD],0)		
				
			OR  isnull(T.[SUMMABLE_CEDED_Brokerage],0)							<> isnull(S.[SUMMABLE_CEDED_Brokerage],0)		
			OR  isnull(T.[SUMMABLE_CEDED_Brokerage_USD],0) 						<> isnull(S.[SUMMABLE_CEDED_Brokerage_USD],0)		
			OR  isnull(T.[SUMMABLE_CEDED_Commission],0)							<> isnull(S.[SUMMABLE_CEDED_Commission],0)		
			OR  isnull(T.[SUMMABLE_CEDED_Commission_USD],0)						<> isnull(S.[SUMMABLE_CEDED_Commission_USD],0)		
			OR  isnull(T.[SUMMABLE_CEDED_tax_nonrefund],0)						<> isnull(S.[SUMMABLE_CEDED_tax_nonrefund],0)		
			OR  isnull(T.[SUMMABLE_CEDED_tax_nonrefund_USD],0)					<> isnull(S.[SUMMABLE_CEDED_tax_nonrefund_USD],0)		
			OR  isnull(T.[SUMMABLE_CEDED_tax_on_prem],0)						<> isnull(S.[SUMMABLE_CEDED_tax_on_prem],0)		
			OR  isnull(T.[SUMMABLE_CEDED_tax_on_prem_USD],0)					<> isnull(S.[SUMMABLE_CEDED_tax_on_prem_USD],0)		
			OR  isnull(T.[SUMMABLE_CEDED_Tax_refund] ,0)						<> isnull(S.[SUMMABLE_CEDED_Tax_refund],0)		
			OR  isnull(T.[SUMMABLE_CEDED_Tax_refund_USD],0)						<> isnull(S.[SUMMABLE_CEDED_Tax_refund_USD],0)		

			OR  isnull(T.[SUMMABLE_Brokerage],0)								<> isnull(S.[SUMMABLE_Brokerage],0)		
			OR  isnull(T.[SUMMABLE_Brokerage_USD],0) 							<> isnull(S.[SUMMABLE_Brokerage_USD],0)		
			OR  isnull(T.[SUMMABLE_Commission],0)								<> isnull(S.[SUMMABLE_Commission],0)		
			OR  isnull(T.[SUMMABLE_Commission_USD],0)							<> isnull(S.[SUMMABLE_Commission_USD],0)		
			OR  isnull(T.[SUMMABLE_tax_nonrefund],0)							<> isnull(S.[SUMMABLE_tax_nonrefund],0)		
			OR  isnull(T.[SUMMABLE_tax_nonrefund_USD],0)						<> isnull(S.[SUMMABLE_tax_nonrefund_USD],0)		
			OR  isnull(T.[SUMMABLE_tax_on_prem],0)								<> isnull(S.[SUMMABLE_tax_on_prem],0)		
			OR  isnull(T.[SUMMABLE_tax_on_prem_USD],0)							<> isnull(S.[SUMMABLE_tax_on_prem_USD],0)		
			OR  isnull(T.[SUMMABLE_Tax_refund] ,0)								<> isnull(S.[SUMMABLE_Tax_refund],0)		
			OR  isnull(T.[SUMMABLE_Tax_refund_USD],0)							<> isnull(S.[SUMMABLE_Tax_refund_USD],0)		

			


			OR  isnull(T.[SUMMABLE_Profit_Commission_Paid],0)					<> isnull(S.[SUMMABLE_Profit_Commission_Paid],0)		
			OR  isnull(T.[SUMMABLE_Profit_Commission_Paid_USD],0) 				<> isnull(S.[SUMMABLE_Profit_Commission_Paid_USD],0)		
			OR  isnull(T.[SUMMABLE_CEDED_Profit_Commission_Paid],0)				<> isnull(S.[SUMMABLE_CEDED_Profit_Commission_Paid],0)		
			OR  isnull(T.[SUMMABLE_CEDED_Profit_Commission_Paid_USD],0) 		<> isnull(S.[SUMMABLE_CEDED_Profit_Commission_Paid_USD],0)	




			OR  isnull(T.[SUMMABLE_Sliding_Scale_Commission],0)					<> isnull(S.[SUMMABLE_Sliding_Scale_Commission],0)		
			OR  isnull(T.[SUMMABLE_Sliding_Scale_Commission_USD],0) 			<> isnull(S.[SUMMABLE_Sliding_Scale_Commission_USD],0)		
			OR  isnull(T.[SUMMABLE_CEDED_Sliding_Scale_Commission],0)			<> isnull(S.[SUMMABLE_CEDED_Sliding_Scale_Commission],0)		
			OR  isnull(T.[SUMMABLE_CEDED_Sliding_Scale_Commission_USD],0) 		<> isnull(S.[SUMMABLE_CEDED_Sliding_Scale_Commission_USD],0)	

			OR  isnull(T.[SUMMABLE_Overrider_Commission],0)						<> isnull(S.[SUMMABLE_Overrider_Commission],0)		
			OR  isnull(T.[SUMMABLE_Overrider_Commission_USD],0) 				<> isnull(S.[SUMMABLE_Overrider_Commission_USD],0)		
			OR  isnull(T.[SUMMABLE_CEDED_Overrider_Commission],0)				<> isnull(S.[SUMMABLE_CEDED_Overrider_Commission],0)		
			OR  isnull(T.[SUMMABLE_CEDED_Overrider_Commission_USD],0) 			<> isnull(S.[SUMMABLE_CEDED_Overrider_Commission_USD],0)	


			OR  isnull(T.[SUMMABLE_Provisional_Commission],0)					<> isnull(S.[SUMMABLE_Provisional_Commission],0)		
			OR  isnull(T.[SUMMABLE_Provisional_Commission_USD],0) 				<> isnull(S.[SUMMABLE_Provisional_Commission_USD],0)		
			OR  isnull(T.[SUMMABLE_CEDED_Provisional_Commission],0)				<> isnull(S.[SUMMABLE_CEDED_Provisional_Commission],0)		
			OR  isnull(T.[SUMMABLE_CEDED_Provisional_Commission_USD],0) 		<> isnull(S.[SUMMABLE_CEDED_Provisional_Commission_USD],0)	

			OR  isnull(T.[SUMMABLE_Deferred_Commission],0)						<> isnull(S.[SUMMABLE_Deferred_Commission],0)		
			OR  isnull(T.[SUMMABLE_Deferred_Commission_USD],0) 					<> isnull(S.[SUMMABLE_Deferred_Commission_USD],0)		
			OR  isnull(T.[SUMMABLE_CEDED_Deferred_Commission],0)				<> isnull(S.[SUMMABLE_CEDED_Deferred_Commission],0)		
			OR  isnull(T.[SUMMABLE_CEDED_Deferred_Commission_USD],0) 			<> isnull(S.[SUMMABLE_CEDED_Deferred_Commission_USD],0)	


			OR  isnull(T.[SUMMABLE_int_funds_gross],0)							<> isnull(S.[SUMMABLE_int_funds_gross],0)		
			OR  isnull(T.[SUMMABLE_int_funds_gross_USD],0) 						<> isnull(S.[SUMMABLE_int_funds_gross_USD],0)		
			OR  isnull(T.[SUMMABLE_CEDED_int_funds_gross],0)					<> isnull(S.[SUMMABLE_CEDED_int_funds_gross],0)		
			OR  isnull(T.[SUMMABLE_CEDED_int_funds_gross_USD],0) 				<> isnull(S.[SUMMABLE_CEDED_int_funds_gross_USD],0)	


			OR  isnull(T.[SUMMABLE_int_funds_wth],0)							<> isnull(S.[SUMMABLE_int_funds_wth],0)		
			OR  isnull(T.[SUMMABLE_int_funds_wth_USD],0) 						<> isnull(S.[SUMMABLE_int_funds_wth_USD],0)		
			OR  isnull(T.[SUMMABLE_CEDED_int_funds_wth],0)						<> isnull(S.[SUMMABLE_CEDED_int_funds_wth],0)		
			OR  isnull(T.[SUMMABLE_CEDED_int_funds_wth_USD],0) 					<> isnull(S.[SUMMABLE_CEDED_int_funds_wth_USD],0)	

			OR  isnull(T.[SUMMABLE_fire_prevent_fund],0)						<> isnull(S.[SUMMABLE_fire_prevent_fund],0)		
			OR  isnull(T.[SUMMABLE_fire_prevent_fund_USD],0) 					<> isnull(S.[SUMMABLE_fire_prevent_fund_USD],0)		
			OR  isnull(T.[SUMMABLE_CEDED_fire_prevent_fund],0)					<> isnull(S.[SUMMABLE_CEDED_fire_prevent_fund],0)		
			OR  isnull(T.[SUMMABLE_CEDED_fire_prevent_fund_USD],0) 				<> isnull(S.[SUMMABLE_CEDED_fire_prevent_fund_USD],0)	

			OR  isnull(T.[SUMMABLE_xch_diff],0)									<> isnull(S.[SUMMABLE_xch_diff],0)		
			OR  isnull(T.[SUMMABLE_xch_diff_USD],0) 							<> isnull(S.[SUMMABLE_xch_diff_USD],0)		
			OR  isnull(T.[SUMMABLE_CEDED_xch_diff],0)							<> isnull(S.[SUMMABLE_CEDED_xch_diff],0)		
			OR  isnull(T.[SUMMABLE_CEDED_xch_diff_USD],0) 						<> isnull(S.[SUMMABLE_CEDED_xch_diff_USD],0)	

			OR  isnull(T.SUMMABLE_NO_CLM_RBT,0)									<> isnull(S.SUMMABLE_NO_CLM_RBT,0)		
			OR  isnull(T.SUMMABLE_NO_CLM_RBT_USD,0) 							<> isnull(S.SUMMABLE_NO_CLM_RBT_USD,0)		
			OR  isnull(T.SUMMABLE_CEDED_NO_CLM_RBT,0)							<> isnull(S.SUMMABLE_CEDED_NO_CLM_RBT,0)		
			OR  isnull(T.SUMMABLE_CEDED_NO_CLM_RBT_USD,0) 						<> isnull(S.SUMMABLE_CEDED_NO_CLM_RBT_USD,0)	
			OR  isnull(T.SUMMABLE_funds_withheld_premium,0)						<> isnull(S.SUMMABLE_funds_withheld_premium,0)
			OR  isnull(T.SUMMABLE_funds_withheld_premium_USD,0)					<> isnull(S.SUMMABLE_funds_withheld_premium_USD,0)
			OR  isnull(T.SUMMABLE_funds_released_premium,0)						<> isnull(S.SUMMABLE_funds_released_premium,0)
			OR  isnull(T.SUMMABLE_funds_released_premium_USD,0)					<> isnull(S.SUMMABLE_funds_released_premium_USD,0)
			OR  isnull(T.SUMMABLE_funds_withheld_losses,0)						<> isnull(S.SUMMABLE_funds_withheld_losses,0)
			OR  isnull(T.SUMMABLE_funds_withheld_losses_USD,0)					<> isnull(S.SUMMABLE_funds_withheld_losses_USD,0)
--			OR  isnull(T.SUMMABLE_funds_released_losses,0)						<> isnull(S.SUMMABLE_funds_released_losses,0)
--			OR  isnull(T.SUMMABLE_funds_released_losses_USD,0)					<> isnull(S.SUMMABLE_funds_released_losses_USD,0)
			OR  isnull(T.SUMMABLE_deferred_withheld,0)							<> isnull(S.SUMMABLE_deferred_withheld,0)
			OR  isnull(T.SUMMABLE_deferred_withheld_USD,0)						<> isnull(S.SUMMABLE_deferred_withheld_USD,0)
			OR  isnull(T.SUMMABLE_deferred_released,0)							<> isnull(S.SUMMABLE_deferred_released,0)
			OR  isnull(T.SUMMABLE_deferred_released_USD,0)						<> isnull(S.SUMMABLE_deferred_released_USD,0)
			OR  isnull(T.SUMMABLE_CEDED_funds_withheld_premium,0)				<> isnull(S.SUMMABLE_CEDED_funds_withheld_premium,0)
			OR  isnull(T.SUMMABLE_CEDED_funds_withheld_premium_USD,0)			<> isnull(S.SUMMABLE_CEDED_funds_withheld_premium_USD,0)
			OR  isnull(T.SUMMABLE_CEDED_funds_released_premium,0)				<> isnull(S.SUMMABLE_CEDED_funds_released_premium,0)
			OR  isnull(T.SUMMABLE_CEDED_funds_released_premium_USD,0)			<> isnull(S.SUMMABLE_CEDED_funds_released_premium_USD,0)
			OR  isnull(T.SUMMABLE_CEDED_funds_withheld_losses,0)					<> isnull(S.SUMMABLE_CEDED_funds_withheld_losses,0)
			OR  isnull(T.SUMMABLE_CEDED_funds_withheld_losses_USD,0)				<> isnull(S.SUMMABLE_CEDED_funds_withheld_losses_USD,0)
--			OR  isnull(T.SUMMABLE_CEDED_funds_released_losses,0)				<> isnull(S.SUMMABLE_CEDED_funds_released_losses,0)
--			OR  isnull(T.SUMMABLE_CEDED_funds_released_losses_USD,0)			<> isnull(S.SUMMABLE_CEDED_funds_released_losses_USD,0)
			OR  isnull(T.SUMMABLE_CEDED_deferred_withheld,0)						<> isnull(S.SUMMABLE_CEDED_deferred_withheld,0)
			OR  isnull(T.SUMMABLE_CEDED_deferred_withheld_USD,0)					<> isnull(S.SUMMABLE_CEDED_deferred_withheld_USD,0)
			OR  isnull(T.SUMMABLE_CEDED_deferred_released,0)					<> isnull(S.SUMMABLE_CEDED_deferred_released,0)
			OR  isnull(T.SUMMABLE_CEDED_deferred_released_USD,0)				<> isnull(S.SUMMABLE_CEDED_deferred_released_USD,0)

		)
		THEN 
		UPDATE  SET 
				-- Update ASLOB even though it is older than this month
				
				 --T.[aslob]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[aslob]												else T.[aslob] end
				 T.[aslob]												= S.[aslob] --replaced by L10
				,T.ceded_Contract_NBR									= case when  S.reg_Date = @CURRENT_REG_DATE then S.ceded_Contract_NBR									else T.ceded_Contract_NBR end
								
				
				,T.Financial_LOB										= case when  S.reg_Date = @CURRENT_REG_DATE then S.Financial_LOB										else T.Financial_LOB end
				,T.t7_code												= case when  S.reg_Date = @CURRENT_REG_DATE then S.t7_code												else T.t7_code end
				,T.t8_code												= case when  S.reg_Date = @CURRENT_REG_DATE then S.t8_code												else T.t8_code end
				,T.t9_code												= case when  S.reg_Date = @CURRENT_REG_DATE then S.t9_code												else T.t9_code end				
				,T.InsurerCode											= case when  S.reg_Date = @CURRENT_REG_DATE then S.InsurerCode											else T.InsurerCode end				
				,T.[TIRS_ORIG_CURR_NAME]								= case when  S.reg_Date = @CURRENT_REG_DATE then S.[TIRS_ORIG_CURR_NAME]								else T.[TIRS_ORIG_CURR_NAME] end				
				,T.actuariallob											= case when  S.reg_Date = @CURRENT_REG_DATE then S.actuariallob											else T.actuariallob end				

				,T.RPT_OFC_NM											= case when  S.reg_Date = @CURRENT_REG_DATE then S.RPT_OFF_NAME											else T.RPT_OFC_NM end				


			
				,T.[MBU]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[MBU]												else T.[MBU] end				
				,T.[L01]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L01]												else T.[L01] end				
				,T.[L02]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L02]												else T.[L02] end				
				,T.[L03]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L03]												else T.[L03] end				
				,T.[L06]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L06]												else T.[L06] end				
				,T.[L07]												= S.[L07]				
				,T.[L10]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L10]												else T.[L10] end				
				,T.[GD1]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[GD1]												else T.[GD1] end	
							
				,T.[RPTCURR1_CD]										= case when  S.reg_Date = @CURRENT_REG_DATE then S.[RPTCURR1_CD]										else T.[RPTCURR1_CD] end				
				,T.[RPTCURR2_CD]										= case when  S.reg_Date = @CURRENT_REG_DATE then S.[RPTCURR2_CD]										else T.[RPTCURR2_CD] END
												
				,T.RPTCURR1											= case when  S.reg_Date = @CURRENT_REG_DATE then S.RPTCURR1												else T.RPTCURR1 end				
				,T.RPTCURR2											= case when  S.reg_Date = @CURRENT_REG_DATE then S.RPTCURR2												else T.RPTCURR2 end											
				--,T.RPTCURR1												=   S.RPTCURR1									
				--,T.RPTCURR2												=   S.RPTCURR2
														
				--,T.topside_reg_date										=   S.Topside_reg_Date
				,T.topside_reg_date										= case when  S.reg_Date = @CURRENT_REG_DATE then S.topside_reg_date										else T.topside_reg_date end				

				--,T.solvency_II_regulatory_key							= case when  S.reg_Date = @CURRENT_REG_DATE then S.solvency_II_regulatory_key							else T.solvency_II_regulatory_key end				
				,T.solvency_II_regulatory_key							= S.solvency_II_regulatory_key
				,T.[CLMS_PROCSS_CLM_DEPT]								= case when  S.reg_Date = @CURRENT_REG_DATE then S.[CLMS_PROCSS_CLM_DEPT]								else T.[CLMS_PROCSS_CLM_DEPT] end						
				,T.ICP_CEDED_FLG										= S.ICP_CEDED_FLG
			--	,T.[TIRS_UW_ASSM_CEDED_NAME]							= case when  S.reg_Date = @CURRENT_REG_DATE then S.[TIRS_UW_ASSM_CEDED_NAME]							else T.[TIRS_UW_ASSM_CEDED_NAME] end
				,T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES]					= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES]					else T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES] end	
				,T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD]				else T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD]	end	
				,T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate]				else T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate]	end	
				,T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD]			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD]			else T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD]end	
				,T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium]			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium]			else T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium]	end	
				,T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD]		= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD]		else T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD]	end	
				,T.[SUMMABLE_UEPR] 										= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_UEPR]										else T.[SUMMABLE_UEPR]				end	

				,T.[SUMMABLE_UEPR_RPT_CURR1]							=	S.[SUMMABLE_UEPR_RPT_CURR1]
				,T.[SUMMABLE_UEPR_RPT_CURR2]							=	S.[SUMMABLE_UEPR_RPT_CURR2]
				,T.[SUMMABLE_DAC_RPT_CURR1]								=	S.[SUMMABLE_DAC_RPT_CURR1]
				,T.[SUMMABLE_DAC_RPT_CURR2]								=	S.[SUMMABLE_DAC_RPT_CURR2]

	
				,T.[SUMMABLE_DAC] 										= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_DAC]										else T.[SUMMABLE_DAC]				end	
				,T.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES]				else T.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES]		end	
				,T.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD]			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD]			else T.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD]	end	
				,T.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate]			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate]			else T.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate]	end	
				,T.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD]		= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD]		else T.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD]end	
				,T.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium]		= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium]		else T.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium]	end	
				,T.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD]	= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD]	else T.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD]	end	
				,T.[SUMMABLE_CEDED_UEPR]								= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_UEPR]								else T.[SUMMABLE_CEDED_UEPR]		end	
				,T.[Blended_Rate]										= case when  S.reg_Date = @CURRENT_REG_DATE then S.[Blended_Rate]										else T.[Blended_Rate]				end	
				,T.[SUMMABLE_UEPR_USD]									= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_UEPR_USD]									else T.[SUMMABLE_UEPR_USD]			end	
				,T.[SUMMABLE_CEDED_UEPR_USD]							= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_UEPR_USD]							else T.[SUMMABLE_CEDED_UEPR_USD]	end	
				,T.[SUMMABLE_DAC_USD]									= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_DAC_USD]									else T.[SUMMABLE_DAC_USD]			end	
				,T.[SUMMABLE_CEDED_DAC_USD]								= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_DAC_USD]								else T.[SUMMABLE_CEDED_DAC_USD]		end	
				,T.[SUMMABLE_CEDED_DAC]									= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_DAC]									else T.[SUMMABLE_CEDED_DAC]		end	
					

				
				,T.[SUMMABLE_Brokerage]									=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Brokerage]									else T.[SUMMABLE_Brokerage]		end						
				,T.[SUMMABLE_Brokerage_USD]								=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Brokerage_USD]								else T.[SUMMABLE_Brokerage_USD]		end	
				,T.[SUMMABLE_CEDED_Brokerage]							=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_Brokerage]								else T.[SUMMABLE_CEDED_Brokerage]		end						
				,T.[SUMMABLE_CEDED_Brokerage_USD]						=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_Brokerage_USD]							else T.[SUMMABLE_CEDED_Brokerage_USD]		end	

				,T.[SUMMABLE_Commission]								=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Commission]									else T.[SUMMABLE_Commission]	end				
				,T.[SUMMABLE_Commission_USD]							=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Commission_USD]								else T.[SUMMABLE_Commission_USD]		end	
				,T.[SUMMABLE_CEDED_Commission]							=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_Commission]							else T.[SUMMABLE_CEDED_Commission]		end	
				,T.[SUMMABLE_CEDED_Commission_USD]						=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_Commission_USD]						else T.[SUMMABLE_CEDED_Commission_USD]		end	
				
				,T.[SUMMABLE_tax_nonrefund]								=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_tax_nonrefund]								else T.[SUMMABLE_tax_nonrefund]		end	
				,T.[SUMMABLE_tax_nonrefund_USD]							=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_tax_nonrefund_USD]							else T.[SUMMABLE_tax_nonrefund_USD]		end	
				,T.[SUMMABLE_CEDED_tax_nonrefund]						=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_tax_nonrefund]							else T.[SUMMABLE_CEDED_tax_nonrefund]		end				
				,T.[SUMMABLE_CEDED_tax_nonrefund_USD]					=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_tax_nonrefund_USD]						else T.[SUMMABLE_CEDED_tax_nonrefund_USD]		end	
				
				,T.[SUMMABLE_tax_on_prem]								=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_tax_on_prem]									else T.[SUMMABLE_tax_on_prem]		end	
				,T.[SUMMABLE_tax_on_prem_USD]							=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_tax_on_prem_USD]								else T.[SUMMABLE_tax_on_prem_USD]		end								
				,T.[SUMMABLE_CEDED_tax_on_prem]							=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_tax_on_prem]							else T.[SUMMABLE_CEDED_tax_on_prem]		end					
				,T.[SUMMABLE_CEDED_tax_on_prem_USD]						=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_tax_on_prem_USD]						else T.[SUMMABLE_CEDED_tax_on_prem_USD]		end		
				
				,T.[SUMMABLE_Tax_refund]								=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Tax_refund]									else T.[SUMMABLE_Tax_refund]		end	
				,T.[SUMMABLE_Tax_refund_USD]							=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Tax_refund_USD]								else T.[SUMMABLE_Tax_refund_USD]		end									
				,T.[SUMMABLE_CEDED_Tax_refund]							=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_Tax_refund]							else T.[SUMMABLE_CEDED_Tax_refund]		end				
				,T.[SUMMABLE_CEDED_Tax_refund_USD]						=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_Tax_refund_USD]						else T.[SUMMABLE_CEDED_Tax_refund_USD]		end	
				

				,T.[SUMMABLE_Profit_Commission_Paid]					=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Profit_Commission_Paid]						else T.[SUMMABLE_Profit_Commission_Paid]		end	
				,T.[SUMMABLE_Profit_Commission_Paid_USD]				=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Profit_Commission_Paid_USD]					else T.[SUMMABLE_Profit_Commission_Paid_USD]		end								
				,T.[SUMMABLE_CEDED_Profit_Commission_Paid]				=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_Profit_Commission_Paid]				else T.[SUMMABLE_CEDED_Profit_Commission_Paid]		end	
				,T.[SUMMABLE_CEDED_Profit_Commission_Paid_USD]			=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_Profit_Commission_Paid_USD]			else T.[SUMMABLE_CEDED_Profit_Commission_Paid_USD]		end	
				

				,T.[SUMMABLE_Sliding_Scale_Commission]					=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Sliding_Scale_Commission]					else T.[SUMMABLE_Sliding_Scale_Commission]		end	
				,T.[SUMMABLE_Sliding_Scale_Commission_USD]				=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Sliding_Scale_Commission_USD]				else T.[SUMMABLE_Sliding_Scale_Commission_USD]		end								
				,T.[SUMMABLE_CEDED_Sliding_Scale_Commission]			=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_Sliding_Scale_Commission]				else T.[SUMMABLE_CEDED_Sliding_Scale_Commission]		end			
				,T.[SUMMABLE_CEDED_Sliding_Scale_Commission_USD]		=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_Sliding_Scale_Commission_USD]			else T.[SUMMABLE_CEDED_Sliding_Scale_Commission_USD]		end	

				,T.[SUMMABLE_Overrider_Commission]						=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Overrider_Commission]						else T.[SUMMABLE_Overrider_Commission]		end	
				,T.[SUMMABLE_Overrider_Commission_USD]					=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Overrider_Commission_USD]					else T.[SUMMABLE_Overrider_Commission_USD]		end							
				,T.[SUMMABLE_CEDED_Overrider_Commission]				=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_Overrider_Commission]					else T.[SUMMABLE_CEDED_Overrider_Commission]		end		
				,T.[SUMMABLE_CEDED_Overrider_Commission_USD]			=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_Overrider_Commission_USD]				else T.[SUMMABLE_CEDED_Overrider_Commission_USD]		end	


				,T.[SUMMABLE_Provisional_Commission]					=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Provisional_Commission]						else T.[SUMMABLE_Provisional_Commission]		end	
				,T.[SUMMABLE_Provisional_Commission_USD]				=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Provisional_Commission_USD]					else T.[SUMMABLE_Provisional_Commission_USD]		end										
				,T.[SUMMABLE_CEDED_Provisional_Commission]				=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_Provisional_Commission]				else T.[SUMMABLE_CEDED_Provisional_Commission]		end	
				,T.[SUMMABLE_CEDED_Provisional_Commission_USD]			=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_Provisional_Commission_USD]			else T.[SUMMABLE_CEDED_Provisional_Commission_USD]		end	

				,T.[SUMMABLE_Deferred_Commission]						=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Deferred_Commission]							else T.[SUMMABLE_Deferred_Commission]		end	
				,T.[SUMMABLE_Deferred_Commission_USD]					=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Deferred_Commission_USD]						else T.[SUMMABLE_Deferred_Commission_USD]		end									
				,T.[SUMMABLE_CEDED_Deferred_Commission]					=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_Deferred_Commission]					else T.[SUMMABLE_CEDED_Deferred_Commission]		end				
				,T.[SUMMABLE_CEDED_Deferred_Commission_USD]				=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_Deferred_Commission_USD]				else T.[SUMMABLE_CEDED_Deferred_Commission_USD]		end	

				,T.[SUMMABLE_int_funds_gross]							=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_int_funds_gross]								else T.[SUMMABLE_int_funds_gross]		end	
				,T.[SUMMABLE_int_funds_gross_USD]						=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_int_funds_gross_USD]							else T.[SUMMABLE_int_funds_gross_USD]		end							
				,T.[SUMMABLE_CEDED_int_funds_gross]						=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_int_funds_gross]						else T.[SUMMABLE_CEDED_int_funds_gross]		end			
				,T.[SUMMABLE_CEDED_int_funds_gross_USD]					=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_int_funds_gross_USD]					else T.[SUMMABLE_CEDED_int_funds_gross_USD]		end	

				,T.[SUMMABLE_int_funds_wth]								=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_int_funds_wth]								else T.[SUMMABLE_int_funds_wth]		end	
				,T.[SUMMABLE_int_funds_wth_USD]							=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_int_funds_wth_USD]							else T.[SUMMABLE_int_funds_wth_USD]		end									
				,T.[SUMMABLE_CEDED_int_funds_wth]						=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_int_funds_wth]							else T.[SUMMABLE_CEDED_int_funds_wth]		end		
				,T.[SUMMABLE_CEDED_int_funds_wth_USD]					=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_int_funds_wth_USD]						else T.[SUMMABLE_CEDED_int_funds_wth_USD]		end	

				,T.[SUMMABLE_fire_prevent_fund]							=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_fire_prevent_fund]							else T.[SUMMABLE_fire_prevent_fund]		end	
				,T.[SUMMABLE_fire_prevent_fund_USD]						=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_fire_prevent_fund_USD]						else T.[SUMMABLE_fire_prevent_fund_USD]		end									
				,T.[SUMMABLE_CEDED_fire_prevent_fund]					=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_fire_prevent_fund]						else T.[SUMMABLE_CEDED_fire_prevent_fund]		end		
				,T.[SUMMABLE_CEDED_fire_prevent_fund_USD]				=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_fire_prevent_fund_USD]					else T.[SUMMABLE_CEDED_fire_prevent_fund_USD]		end	

				,T.[SUMMABLE_xch_diff]									=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_xch_diff]									else T.[SUMMABLE_xch_diff]		end	
				,T.[SUMMABLE_xch_diff_USD]								=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_xch_diff_USD]								else T.[SUMMABLE_xch_diff_USD]		end			
				,T.[SUMMABLE_CEDED_xch_diff]							=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_xch_diff]								else T.[SUMMABLE_CEDED_xch_diff]		end			
				,T.[SUMMABLE_CEDED_xch_diff_USD]						=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_xch_diff_USD]							else T.[SUMMABLE_CEDED_xch_diff_USD]		end	


				,T.[SUMMABLE_NO_CLM_RBT]								=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_NO_CLM_RBT]									else T.[SUMMABLE_NO_CLM_RBT]		end	
				,T.[SUMMABLE_NO_CLM_RBT_USD]							=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_NO_CLM_RBT_USD]								else T.[SUMMABLE_NO_CLM_RBT_USD]		end			
				,T.[SUMMABLE_CEDED_NO_CLM_RBT]							=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_NO_CLM_RBT]							else T.[SUMMABLE_CEDED_NO_CLM_RBT]		end			
				,T.[SUMMABLE_CEDED_NO_CLM_RBT_USD]						=   case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CEDED_NO_CLM_RBT_USD]						else T.[SUMMABLE_CEDED_NO_CLM_RBT_USD]		end			

				,T.[SUMMABLE_funds_withheld_premium]						=   case when  1=1 then S.[SUMMABLE_funds_withheld_premium]						else T.[SUMMABLE_funds_withheld_premium]		end
				,T.[SUMMABLE_funds_withheld_premium_USD]					=   case when  1=1 then S.[SUMMABLE_funds_withheld_premium_USD]					else T.[SUMMABLE_funds_withheld_premium_USD]		end
				,T.[SUMMABLE_funds_released_premium]					=   case when  1=1 then S.[SUMMABLE_funds_released_premium]						else T.[SUMMABLE_funds_released_premium]		end
				,T.[SUMMABLE_funds_released_premium_USD]				=   case when  1=1 then S.[SUMMABLE_funds_released_premium_USD]					else T.[SUMMABLE_funds_released_premium_USD]		end
				,T.[SUMMABLE_funds_withheld_losses]						=   case when  1=1 then S.[SUMMABLE_funds_withheld_losses]						else T.[SUMMABLE_funds_withheld_losses]		end
				,T.[SUMMABLE_funds_withheld_losses_USD]					=   case when  1=1 then S.[SUMMABLE_funds_withheld_losses_USD]					else T.[SUMMABLE_funds_withheld_losses_USD]		end
--				,T.[SUMMABLE_funds_released_losses]						=   case when  1=1 then S.[SUMMABLE_funds_released_losses]						else T.[SUMMABLE_funds_released_losses]		end
--				,T.[SUMMABLE_funds_released_losses_USD]					=   case when  1=1 then S.[SUMMABLE_funds_released_losses_USD]					else T.[SUMMABLE_funds_released_losses_USD]		end
				,T.[SUMMABLE_deferred_withheld]							=   case when  1=1 then S.[SUMMABLE_deferred_withheld]							else T.[SUMMABLE_deferred_withheld]		end
				,T.[SUMMABLE_deferred_withheld_USD]						=   case when  1=1 then S.[SUMMABLE_deferred_withheld_USD]						else T.[SUMMABLE_deferred_withheld_USD]		end
				,T.[SUMMABLE_deferred_released]							=   case when  1=1 then S.[SUMMABLE_deferred_released]							else T.[SUMMABLE_deferred_released]		end
				,T.[SUMMABLE_deferred_released_USD]						=   case when  1=1 then S.[SUMMABLE_deferred_released_USD]						else T.[SUMMABLE_deferred_released_USD]		end
				,T.[SUMMABLE_CEDED_funds_withheld_premium]				=   case when  1=1 then S.[SUMMABLE_CEDED_funds_withheld_premium]					else T.[SUMMABLE_CEDED_funds_withheld_premium]		end
				,T.[SUMMABLE_CEDED_funds_withheld_premium_USD]			=   case when  1=1 then S.[SUMMABLE_CEDED_funds_withheld_premium_USD]				else T.[SUMMABLE_CEDED_funds_withheld_premium_USD]		end
				,T.[SUMMABLE_CEDED_funds_released_premium]				=   case when  1=1 then S.[SUMMABLE_CEDED_funds_released_premium]				else T.[SUMMABLE_CEDED_funds_released_premium]		end
				,T.[SUMMABLE_CEDED_funds_released_premium_USD]			=   case when  1=1 then S.[SUMMABLE_CEDED_funds_released_premium_USD]			else T.[SUMMABLE_CEDED_funds_released_premium_USD]		end
				,T.[SUMMABLE_CEDED_funds_withheld_losses]				=   case when  1=1 then S.[SUMMABLE_CEDED_funds_withheld_losses]					else T.[SUMMABLE_CEDED_funds_withheld_losses]		end
				,T.[SUMMABLE_CEDED_funds_withheld_losses_USD]			=   case when  1=1 then S.[SUMMABLE_CEDED_funds_withheld_losses_USD]				else T.[SUMMABLE_CEDED_funds_withheld_losses_USD]		end
--				,T.[SUMMABLE_CEDED_funds_released_losses]				=   case when  1=1 then S.[SUMMABLE_CEDED_funds_released_losses]					else T.[SUMMABLE_CEDED_funds_released_losses]		end
--				,T.[SUMMABLE_CEDED_funds_released_losses_USD]			=   case when  1=1 then S.[SUMMABLE_CEDED_funds_released_losses_USD]				else T.[SUMMABLE_CEDED_funds_released_losses_USD]		end
				,T.[SUMMABLE_CEDED_deferred_withheld]					=   case when  1=1 then S.[SUMMABLE_CEDED_deferred_withheld]						else T.[SUMMABLE_CEDED_deferred_withheld]		end
				,T.[SUMMABLE_CEDED_deferred_withheld_USD]				=   case when  1=1 then S.[SUMMABLE_CEDED_deferred_withheld_USD]					else T.[SUMMABLE_CEDED_deferred_withheld_USD]		end
				,T.[SUMMABLE_CEDED_deferred_released]					=   case when  1=1 then S.[SUMMABLE_CEDED_deferred_released]						else T.[SUMMABLE_CEDED_deferred_released]		end
				,T.[SUMMABLE_CEDED_deferred_released_USD]				=   case when  1=1 then S.[SUMMABLE_CEDED_deferred_released_USD]					else T.[SUMMABLE_CEDED_deferred_released_USD]		end


				,T.[MATCH_SOURCE_FLAG]									= case when  S.reg_Date = @CURRENT_REG_DATE then 1														else 0 end 
				---  Store all the values that changed and had reg dates in prior months.  These should be reviewed and the row should be deleted in the the case that the update is approved.	
			
				,T.[Unmatched_Fields]=
					  CASE WHEN isnull(T.[aslob],'')											<> isnull(S.[aslob],'')						THEN CHAR(13)+CHAR(10)+ 'aslob:' + isnull(T.aslob,'') + ' -> '  +  isnull(S.aslob,'')  ELSE '' END   
					+ CASE WHEN isnull(T.CEDED_Contract_NBR,'')									<> isnull(S.CEDED_Contract_NBR,'')			THEN CHAR(13)+CHAR(10)+'CEDED_Contract_NBR:' + isnull(T.CEDED_Contract_NBR,'') + ' -> '  +  isnull(S.CEDED_Contract_NBR,'')  ELSE '' END  
					+ CASE WHEN isnull(T.Financial_LOB,'')										<> isnull(S.Financial_LOB,'')				THEN CHAR(13)+CHAR(10)+'Financial_LOB:' + isnull(T.Financial_LOB,'') + ' -> '  +  isnull(S.Financial_LOB,'')  ELSE '' END   
					+ CASE WHEN isnull(T.t7_code,'')											<> isnull(S.T7_Code,'')						THEN CHAR(13)+CHAR(10)+'T7_Code:' + isnull(T.T7_Code,'') + ' -> '  +  isnull(S.T7_Code,'')  ELSE '' END   
					+ CASE WHEN isnull(T.t8_code,'')											<> isnull(S.T8_Code,'')						THEN CHAR(13)+CHAR(10)+'T8_Code:' + isnull(T.T8_Code,'') + ' -> '  +  isnull(S.T8_Code,'')  ELSE '' END   
					+ CASE WHEN isnull(T.t9_code,'')											<> isnull(S.T9_code,'')						THEN CHAR(13)+CHAR(10)+'T9_code:' + isnull(T.T9_code,'') + ' -> '  +  isnull(S.T9_code,'')  ELSE '' END   
					+ CASE WHEN isnull(T.InsurerCode,'')										<> isnull(S.InsurerCode,'')					THEN CHAR(13)+CHAR(10)+'InsurerCode:' + isnull(T.InsurerCode,'') + ' -> '  +  isnull(S.InsurerCode,'')  ELSE '' END   
					+ CASE WHEN isnull(T.[TIRS_ORIG_CURR_NAME],'')								<> isnull(S.[TIRS_ORIG_CURR_NAME],'')		THEN CHAR(13)+CHAR(10)+'TIRS_ORIG_CURR_NAME:' + isnull(T.[TIRS_ORIG_CURR_NAME],'') + ' -> '  +  isnull(S.[TIRS_ORIG_CURR_NAME],'')  ELSE '' END   

					+ CASE WHEN isnull(T.RPT_OFC_NM,'')											<> isnull(S.RPT_OFF_NAME,'')				THEN CHAR(13)+CHAR(10)+'RPT_OFC_NM:' + isnull(T.RPT_OFC_NM,'') + ' -> '  +  isnull(S.RPT_OFF_NAME,'')  ELSE '' END   

					+ CASE WHEN isnull(T.actuariallob,'')										<> isnull(S.actuariallob,'')				THEN CHAR(13)+CHAR(10)+'actuariallob:' + isnull(T.actuariallob,'') + ' -> '  +  isnull(S.actuariallob,'')  ELSE '' END   

					+ CASE WHEN isnull(T.topside_reg_date,'')									<> isnull(S.topside_reg_date,'')			THEN CHAR(13)+CHAR(10)+'topside_reg_date:' + ISNULL(FORMAT(T.topside_reg_date, 'yyyy/MM', 'en-US' ),'') + ' -> ' + ISNULL(FORMAT(S.topside_reg_date, 'yyyy/MM', 'en-US' ),'')  ELSE '' END   



					+ CASE WHEN isnull(T.[MBU],'')												<> isnull(S.[MBU],'')						THEN CHAR(13)+CHAR(10)+'MBU:' + isnull(T.[MBU],'') + ' -> '  +  isnull(S.[MBU],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L01],'')												<> isnull(S.[L01],'')						THEN CHAR(13)+CHAR(10)+'L01:' + isnull(T.[L01],'') + ' -> '  +  isnull(S.[L01],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L02],'')												<> isnull(S.[L02],'')						THEN CHAR(13)+CHAR(10)+'L02:' + isnull(T.[L02],'') + ' -> '  +  isnull(S.[L02],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L03],'')												<> isnull(S.[L03],'')						THEN CHAR(13)+CHAR(10)+'L03:' + isnull(T.[L03],'') + ' -> '  +  isnull(S.[L03],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L04],'')												<> isnull(S.[L04],'')						THEN CHAR(13)+CHAR(10)+'L04:' + isnull(T.[L04],'') + ' -> '  +  isnull(S.[L04],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L06],'')												<> isnull(S.[L06],'')						THEN CHAR(13)+CHAR(10)+'L06:' + isnull(T.[L06],'') + ' -> '  +  isnull(S.[L06],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L07],'')												<> isnull(S.[L07],'')						THEN CHAR(13)+CHAR(10)+'L07:' + isnull(T.[L07],'') + ' -> '  +  isnull(S.[L07],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L10],'')												<> isnull(S.[L10],'')						THEN CHAR(13)+CHAR(10)+'L10:' + isnull(T.[L10],'') + ' -> '  +  isnull(S.[L10],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[GD1],'')												<> isnull(S.[GD1],'')						THEN CHAR(13)+CHAR(10)+'GD1:' + isnull(T.[GD1],'') + ' -> '  +  isnull(S.[GD1],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[RPTCURR1_CD],'')										<> isnull(S.[RPTCURR1_CD],'')				THEN CHAR(13)+CHAR(10)+'RPTCURR1_CD:' + isnull(T.[RPTCURR1_CD],'') + ' -> '  +  isnull(S.[RPTCURR1_CD],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[RPTCURR2_CD],'')										<> isnull(S.[RPTCURR2_CD],'')				THEN CHAR(13)+CHAR(10)+'RPTCURR2_CD:' + isnull(T.[RPTCURR2_CD],'') + ' -> '  +  isnull(S.[RPTCURR2_CD],'')  ELSE '' END   
			

					+ CASE WHEN isnull(CAST(T.RPTCURR1  AS numeric(9,6)),0)						<> isnull(CAST(S.RPTCURR1  AS numeric(9,6)),0)	THEN CHAR(13)+CHAR(10)+'RPTCURR1:'  + convert(varchar, isnull(T.RPTCURR1,0), 1) +  ' -> '   +  convert(varchar, isnull(S.RPTCURR1,0), 1) ELSE '' END   
					+ CASE WHEN isnull(CAST(T.RPTCURR2  AS numeric(9,6)),0)						<> isnull(CAST(S.RPTCURR2  AS numeric(9,6)),0)	THEN CHAR(13)+CHAR(10)+'RPTCURR2:'  + convert(varchar, isnull(T.RPTCURR2,0), 1) +  ' -> '   +  convert(varchar, isnull(S.RPTCURR2,0), 1) ELSE '' END   
	
					
					+ CASE WHEN isnull(T.solvency_II_regulatory_key,0)							<> isnull(S.solvency_II_regulatory_key,0)	THEN CHAR(13)+CHAR(10)+'solvency_II_regulatory_key:' + isnull(cast(T.solvency_II_regulatory_key as varchar),'') + ' -> '  +  isnull(cast(S.solvency_II_regulatory_key as varchar),'')  ELSE '' END  
				
					+ CASE WHEN isnull(T.[CLMS_PROCSS_CLM_DEPT],'')								<> isnull(S.[CLMS_PROCSS_CLM_DEPT] ,'')		THEN CHAR(13)+CHAR(10)+'CLMS_PROCSS_CLM_DEPT:' + isnull(T.CLMS_PROCSS_CLM_DEPT,'') + ' -> '  +  isnull(S.CLMS_PROCSS_CLM_DEPT,'')  ELSE '' END   
					+ CASE WHEN isnull(T.ICP_CEDED_FLG,'')										<> isnull(S.ICP_CEDED_FLG ,'')				THEN CHAR(13)+CHAR(10)+'ICP_CEDED_FLG:' + isnull(T.ICP_CEDED_FLG,'') + ' -> '  +  isnull(S.ICP_CEDED_FLG,'')  ELSE '' END   
			--		+ CASE WHEN isnull(T.[TIRS_UW_ASSM_CEDED_NAME],'')							<> isnull(S.[TIRS_UW_ASSM_CEDED_NAME],'')	THEN CHAR(13)+CHAR(10)+'TIRS_UW_ASSM_CEDED_NAME:' + isnull(T.[TIRS_UW_ASSM_CEDED_NAME],'') + ' -> '  +  isnull(S.[TIRS_UW_ASSM_CEDED_NAME],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0)					<> isnull(S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0)				THEN CHAR(13)+CHAR(10)+'SUMMABLE_WRTN_PREM_ALL_DOC_TYPES:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0)				<> isnull(S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate],0)				<> isnull(S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_WRTN_PREM_No_Claims_Rebate:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD],0)			<> isnull(S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium],0)			<> isnull(S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_WRTN_PREM_Reinstatement_Premium:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium],0), 1) ELSE '' END   	
					+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD],0)		<> isnull(S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD],0), 1) ELSE '' END  

					+ CASE WHEN isnull(T.[SUMMABLE_UEPR],0)										<> isnull(S.[SUMMABLE_UEPR],0)									THEN CHAR(13)+CHAR(10)+'SUMMABLE_UEPR:' + convert(varchar, isnull(T.[SUMMABLE_UEPR],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_UEPR],0), 1) ELSE '' END   
				
					+ CASE WHEN isnull(T.[SUMMABLE_DAC],0)										<> isnull(S.[SUMMABLE_DAC],0)									THEN CHAR(13)+CHAR(10)+'SUMMABLE_DAC:' + convert(varchar, isnull(T.[SUMMABLE_DAC],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_DAC],0), 1) ELSE '' END   

					+ CASE WHEN isnull(T.[SUMMABLE_UEPR_RPT_CURR1],0)							<> isnull(S.[SUMMABLE_UEPR_RPT_CURR1],0)						THEN CHAR(13)+CHAR(10)+'SUMMABLE_UEPR_RPT_CURR1:' + convert(varchar, isnull(T.[SUMMABLE_UEPR_RPT_CURR1],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_UEPR_RPT_CURR1],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_UEPR_RPT_CURR2],0)							<> isnull(S.[SUMMABLE_UEPR_RPT_CURR2],0)						THEN CHAR(13)+CHAR(10)+'SUMMABLE_UEPR_RPT_CURR2:' + convert(varchar, isnull(T.[SUMMABLE_UEPR_RPT_CURR2],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_UEPR_RPT_CURR2],0), 1) ELSE '' END   

					+ CASE WHEN isnull(T.[SUMMABLE_DAC_RPT_CURR1],0)							<> isnull(S.[SUMMABLE_DAC_RPT_CURR1],0)							THEN CHAR(13)+CHAR(10)+'SUMMABLE_DAC_RPT_CURR1:' + convert(varchar, isnull(T.SUMMABLE_DAC_RPT_CURR1,0), 1) + ' -> '  +  convert(varchar, isnull(S.SUMMABLE_DAC_RPT_CURR1,0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_DAC_RPT_CURR2],0)							<> isnull(S.[SUMMABLE_DAC_RPT_CURR2],0)							THEN CHAR(13)+CHAR(10)+'SUMMABLE_DAC_RPT_CURR2:' + convert(varchar, isnull(T.SUMMABLE_DAC_RPT_CURR2,0), 1) + ' -> '  +  CONVERT(VARCHAR, ISNULL(S.SUMMABLE_DAC_RPT_CURR2,0), 1) ELSE '' END  

					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES],0)			<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD],0)		<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate],0)			<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD],0)		<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium],0)	<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD],0)<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_UEPR],0)								<> isnull(S.[SUMMABLE_CEDED_UEPR],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_UEPR:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_UEPR],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_UEPR],0), 1) ELSE '' END   
					
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_DAC],0)								<> isnull(S.[SUMMABLE_CEDED_DAC],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_DAC:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_DAC],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_DAC],0), 1) ELSE '' END   


					+ CASE WHEN isnull(T.[Blended_Rate],1)										<> isnull(S.[Blended_Rate],1)				THEN CHAR(13)+CHAR(10)+'Blended_Rate:' + convert(varchar, isnull(T.[Blended_Rate],1), 1) + ' -> '  +  convert(varchar, isnull(S.[Blended_Rate],1), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_UEPR_USD],0)									<> isnull(S.[SUMMABLE_UEPR_USD],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_UEPR_USD:' + convert(varchar, isnull(T.[SUMMABLE_UEPR_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_UEPR_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_UEPR_USD],0)							<> isnull(S.[SUMMABLE_CEDED_UEPR_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_UEPR_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_UEPR_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_UEPR_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_DAC_USD],0)									<> isnull(S.[SUMMABLE_DAC_USD],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_DAC_USD:' + convert(varchar, isnull(T.[SUMMABLE_DAC_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_DAC_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_DAC_USD],0)							<> isnull(S.[SUMMABLE_CEDED_DAC_USD],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_DAC_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_DAC_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_DAC_USD],0), 1) ELSE '' END   	

					+ CASE WHEN isnull(T.[SUMMABLE_Brokerage],0)								<> isnull(S.[SUMMABLE_Brokerage],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_Brokerage:' + convert(varchar, isnull(T.[SUMMABLE_Brokerage],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Brokerage],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_Brokerage_USD],0) 							<> isnull(S.[SUMMABLE_Brokerage_USD],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_Brokerage_USD:' + convert(varchar, isnull(T.[SUMMABLE_Brokerage_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Brokerage_USD],0), 1) ELSE '' END   						
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_Brokerage],0)							<> isnull(S.[SUMMABLE_CEDED_Brokerage],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_Brokerage:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_Brokerage],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_Brokerage],0), 1) ELSE '' END   	
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_Brokerage_USD],0) 						<> isnull(S.[SUMMABLE_CEDED_Brokerage_USD],0)THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_Brokerage_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_Brokerage_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_Brokerage_USD],0), 1) ELSE '' END   		


					+ CASE WHEN isnull(T.[SUMMABLE_Commission],0)								<> isnull(S.[SUMMABLE_Commission],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_Commission:' + convert(varchar, isnull(T.[SUMMABLE_Commission],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Commission],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_Commission_USD],0)							<> isnull(S.[SUMMABLE_Commission_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_Commission_USD:' + convert(varchar, isnull(T.[SUMMABLE_Commission_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Commission_USD],0), 1) ELSE '' END   	
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_Commission],0)							<> isnull(S.[SUMMABLE_CEDED_Commission],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_Commission:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_Commission],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_Commission],0), 1) ELSE '' END   	
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_Commission_USD],0)						<> isnull(S.[SUMMABLE_CEDED_Commission_USD],0)THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_Commission_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_Commission_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_Commission_USD],0), 1) ELSE '' END   		

					+ CASE WHEN isnull(T.[SUMMABLE_tax_nonrefund],0)							<> isnull(S.[SUMMABLE_tax_nonrefund],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_tax_nonrefund:' + convert(varchar, isnull(T.[SUMMABLE_tax_nonrefund],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_tax_nonrefund],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_tax_nonrefund_USD],0)						<> isnull(S.[SUMMABLE_tax_nonrefund_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_tax_nonrefund_USD:' + convert(varchar, isnull(T.[SUMMABLE_tax_nonrefund_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_tax_nonrefund_USD],0), 1) ELSE '' END   	
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_tax_nonrefund],0)						<> isnull(S.[SUMMABLE_CEDED_tax_nonrefund],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_tax_nonrefund:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_tax_nonrefund],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_tax_nonrefund],0), 1) ELSE '' END   	
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_tax_nonrefund_USD],0)					<> isnull(S.[SUMMABLE_CEDED_tax_nonrefund_USD],0)THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_tax_nonrefund_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_tax_nonrefund_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_tax_nonrefund_USD],0), 1) ELSE '' END   		

					+ CASE WHEN isnull(T.[SUMMABLE_tax_on_prem],0)								<> isnull(S.[SUMMABLE_tax_on_prem],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_tax_on_prem:' + convert(varchar, isnull(T.[SUMMABLE_tax_on_prem],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_tax_on_prem],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_tax_on_prem_USD],0)							<> isnull(S.[SUMMABLE_tax_on_prem_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_tax_on_prem_USD:' + convert(varchar, isnull(T.[SUMMABLE_tax_on_prem_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_tax_on_prem_USD],0), 1) ELSE '' END   	
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_tax_on_prem],0)						<> isnull(S.[SUMMABLE_CEDED_tax_on_prem],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_tax_on_prem:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_tax_on_prem],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_tax_on_prem],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_tax_on_prem_USD],0)					<> isnull(S.[SUMMABLE_CEDED_tax_on_prem_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_tax_on_prem_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_tax_on_prem_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_tax_on_prem_USD],0), 1) ELSE '' END   	

					+ CASE WHEN isnull(T.[SUMMABLE_Tax_refund] ,0)								<> isnull(S.[SUMMABLE_Tax_refund],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_Tax_refund:' + convert(varchar, isnull(T.[SUMMABLE_Tax_refund],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Tax_refund],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_Tax_refund_USD],0)							<> isnull(S.[SUMMABLE_Tax_refund_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_Tax_refund_USD:' + convert(varchar, isnull(T.[SUMMABLE_Tax_refund_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Tax_refund_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_Tax_refund] ,0)						<> isnull(S.[SUMMABLE_CEDED_Tax_refund],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_Tax_refund:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_Tax_refund],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_Tax_refund],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_Tax_refund_USD],0)						<> isnull(S.[SUMMABLE_CEDED_Tax_refund_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_Tax_refund_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_Tax_refund_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_Tax_refund_USD],0), 1) ELSE '' END   	



					+ CASE WHEN isnull(T.[SUMMABLE_Profit_Commission_Paid] ,0)					<> isnull(S.[SUMMABLE_Profit_Commission_Paid],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_Profit_Commission_Paid:' + convert(varchar, isnull(T.[SUMMABLE_Profit_Commission_Paid],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Profit_Commission_Paid],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_Profit_Commission_Paid_USD],0)				<> isnull(S.[SUMMABLE_Profit_Commission_Paid_USD],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_Profit_Commission_Paid_USD:' + convert(varchar, isnull(T.[SUMMABLE_Profit_Commission_Paid_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Profit_Commission_Paid_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_Profit_Commission_Paid] ,0)			<> isnull(S.[SUMMABLE_CEDED_Profit_Commission_Paid],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_Profit_Commission_Paid:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_Profit_Commission_Paid],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_Profit_Commission_Paid],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_Profit_Commission_Paid_USD],0)			<> isnull(S.[SUMMABLE_CEDED_Profit_Commission_Paid_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_Profit_Commission_Paid_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_Profit_Commission_Paid_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_Profit_Commission_Paid_USD],0), 1) ELSE '' END   	

					+ CASE WHEN isnull(T.[SUMMABLE_Sliding_Scale_Commission] ,0)				<> isnull(S.[SUMMABLE_Sliding_Scale_Commission],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_Sliding_Scale_Commission:' + convert(varchar, isnull(T.[SUMMABLE_Sliding_Scale_Commission],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Sliding_Scale_Commission],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_Sliding_Scale_Commission_USD],0)				<> isnull(S.[SUMMABLE_Sliding_Scale_Commission_USD],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_Sliding_Scale_Commission_USD:' + convert(varchar, isnull(T.[SUMMABLE_Sliding_Scale_Commission_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Sliding_Scale_Commission_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_Sliding_Scale_Commission] ,0)			<> isnull(S.[SUMMABLE_CEDED_Sliding_Scale_Commission],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_Sliding_Scale_Commission:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_Sliding_Scale_Commission],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_Sliding_Scale_Commission],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_Sliding_Scale_Commission_USD],0)		<> isnull(S.[SUMMABLE_CEDED_Sliding_Scale_Commission_USD],0)THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_Sliding_Scale_Commission_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_Sliding_Scale_Commission_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_Sliding_Scale_Commission_USD],0), 1) ELSE '' END   	

					+ CASE WHEN isnull(T.[SUMMABLE_Overrider_Commission] ,0)					<> isnull(S.[SUMMABLE_Overrider_Commission],0)				THEN CHAR(13)+CHAR(10)+'SUMMABLE_Overrider_Commission:' + convert(varchar, isnull(T.[SUMMABLE_Overrider_Commission],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Overrider_Commission],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_Overrider_Commission_USD],0)					<> isnull(S.[SUMMABLE_Overrider_Commission_USD],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_Overrider_Commission_USD:' + convert(varchar, isnull(T.[SUMMABLE_Overrider_Commission_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Overrider_Commission_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_Overrider_Commission] ,0)				<> isnull(S.[SUMMABLE_CEDED_Overrider_Commission],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_Overrider_Commission:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_Overrider_Commission],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_Overrider_Commission],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_Overrider_Commission_USD],0)			<> isnull(S.[SUMMABLE_CEDED_Overrider_Commission_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_Overrider_Commission_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_Overrider_Commission_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_Overrider_Commission_USD],0), 1) ELSE '' END   	

					+ CASE WHEN isnull(T.[SUMMABLE_Provisional_Commission] ,0)					<> isnull(S.[SUMMABLE_Provisional_Commission],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_Provisional_Commission:' + convert(varchar, isnull(T.[SUMMABLE_Provisional_Commission],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Provisional_Commission],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_Provisional_Commission_USD],0)				<> isnull(S.[SUMMABLE_Provisional_Commission_USD],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_Provisional_Commission_USD:' + convert(varchar, isnull(T.[SUMMABLE_Provisional_Commission_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_Provisional_Commission_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_Provisional_Commission] ,0)			<> isnull(S.[SUMMABLE_CEDED_Provisional_Commission],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_Provisional_Commission:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_Provisional_Commission],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_Provisional_Commission],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_Provisional_Commission_USD],0)			<> isnull(S.[SUMMABLE_CEDED_Provisional_Commission_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_Provisional_Commission_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_Provisional_Commission_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_Provisional_Commission_USD],0), 1) ELSE '' END   	

					+ CASE WHEN isnull(T.[SUMMABLE_Deferred_Commission] ,0)						<> isnull(S.[SUMMABLE_Deferred_Commission],0)				THEN CHAR(13)+CHAR(10)+'SUMMABLE_Deferred_Commission:' + convert(varchar, isnull(T.[SUMMABLE_Deferred_Commission],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Deferred_Commission],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_Deferred_Commission_USD],0)					<> isnull(S.[SUMMABLE_Deferred_Commission_USD],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_Deferred_Commission_USD:' + convert(varchar, isnull(T.[SUMMABLE_Deferred_Commission_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Deferred_Commission_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_Deferred_Commission] ,0)				<> isnull(S.[SUMMABLE_CEDED_Deferred_Commission],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_Deferred_Commission:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_Deferred_Commission],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_Deferred_Commission],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_Deferred_Commission_USD],0)			<> isnull(S.[SUMMABLE_CEDED_Deferred_Commission_USD],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_Deferred_Commission_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_Deferred_Commission_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_Deferred_Commission_USD],0), 1) ELSE '' END   	

	



					+ CASE WHEN isnull(T.[SUMMABLE_int_funds_gross] ,0)							<> isnull(S.[SUMMABLE_int_funds_gross],0)					THEN CHAR(13)+CHAR(10)+'SUMMABLE_int_funds_gross:' + convert(varchar, isnull(T.[SUMMABLE_int_funds_gross],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_int_funds_gross],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_int_funds_gross_USD],0)						<> isnull(S.[SUMMABLE_int_funds_gross_USD],0)				THEN CHAR(13)+CHAR(10)+'SUMMABLE_int_funds_gross_USD:' + convert(varchar, isnull(T.[SUMMABLE_int_funds_gross_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_int_funds_gross_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_int_funds_gross] ,0)					<> isnull(S.[SUMMABLE_CEDED_int_funds_gross],0)				THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_int_funds_gross:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_int_funds_gross],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_int_funds_gross],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_int_funds_gross_USD],0)				<> isnull(S.[SUMMABLE_CEDED_int_funds_gross_USD],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_int_funds_gross_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_int_funds_gross_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_int_funds_gross_USD],0), 1) ELSE '' END   	

					+ CASE WHEN isnull(T.[SUMMABLE_int_funds_wth] ,0)							<> isnull(S.[SUMMABLE_int_funds_wth],0)						THEN CHAR(13)+CHAR(10)+'SUMMABLE_int_funds_wth:' + convert(varchar, isnull(T.[SUMMABLE_int_funds_wth],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_int_funds_wth],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_int_funds_wth_USD],0)						<> isnull(S.[SUMMABLE_int_funds_wth_USD],0)					THEN CHAR(13)+CHAR(10)+'SUMMABLE_int_funds_wth_USD:' + convert(varchar, isnull(T.[SUMMABLE_int_funds_wth_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_int_funds_wth_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_int_funds_wth] ,0)						<> isnull(S.[SUMMABLE_CEDED_int_funds_wth],0)				THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_int_funds_wth:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_int_funds_wth],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_int_funds_wth],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_int_funds_wth_USD],0)					<> isnull(S.[SUMMABLE_CEDED_int_funds_wth_USD],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_int_funds_wth_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_int_funds_wth],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_int_funds_wth_USD],0), 1) ELSE '' END   	


					+ CASE WHEN isnull(T.[SUMMABLE_fire_prevent_fund] ,0)						<> isnull(S.[SUMMABLE_fire_prevent_fund],0)					THEN CHAR(13)+CHAR(10)+'SUMMABLE_fire_prevent_fund:' + convert(varchar, isnull(T.[SUMMABLE_fire_prevent_fund],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_fire_prevent_fund],0), 1)ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_fire_prevent_fund_USD],0)					<> isnull(S.[SUMMABLE_fire_prevent_fund_USD],0)				THEN CHAR(13)+CHAR(10)+'SUMMABLE_fire_prevent_fund_USD:' + convert(varchar, isnull(T.[SUMMABLE_fire_prevent_fund_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_fire_prevent_fund_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_fire_prevent_fund] ,0)					<> isnull(S.[SUMMABLE_CEDED_fire_prevent_fund],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_fire_prevent_fund:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_fire_prevent_fund],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_fire_prevent_fund],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_fire_prevent_fund_USD],0)				<> isnull(S.[SUMMABLE_CEDED_fire_prevent_fund_USD],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_fire_prevent_fund_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_fire_prevent_fund_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_fire_prevent_fund_USD],0), 1) ELSE '' END   	

					+ CASE WHEN isnull(T.[SUMMABLE_xch_diff] ,0)								<> isnull(S.[SUMMABLE_xch_diff],0)							THEN CHAR(13)+CHAR(10)+'SUMMABLE_xch_diff:'			+ convert(varchar, isnull(T.[SUMMABLE_xch_diff],0), 1) + ' -> '				+  convert(varchar, isnull(S.[SUMMABLE_xch_diff],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_xch_diff_USD],0)								<> isnull(S.[SUMMABLE_xch_diff_USD],0)						THEN CHAR(13)+CHAR(10)+'SUMMABLE_xch_diff_USD:'		+ convert(varchar, isnull(T.[SUMMABLE_xch_diff_USD],0), 1) + ' -> '			+  convert(varchar, isnull(S.[SUMMABLE_xch_diff_USD],0), 1) ELSE '' END   		
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_xch_diff] ,0)							<> isnull(S.[SUMMABLE_CEDED_xch_diff],0)					THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_xch_diff:'		+ convert(varchar, isnull(T.[SUMMABLE_CEDED_xch_diff],0), 1) + ' -> '		+  convert(varchar, isnull(S.[SUMMABLE_CEDED_xch_diff],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_xch_diff_USD],0)						<> isnull(S.[SUMMABLE_CEDED_xch_diff_USD],0)				THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_xch_diff_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_xch_diff_USD],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_CEDED_xch_diff_USD],0), 1) ELSE '' END 

					+ CASE WHEN isnull(T.[SUMMABLE_NO_CLM_RBT] ,0)								<> isnull(S.[SUMMABLE_NO_CLM_RBT],0)						THEN CHAR(13)+CHAR(10)+'SUMMABLE_NO_CLM_RBT:'			+ convert(varchar, isnull(T.[SUMMABLE_NO_CLM_RBT],0), 1) + ' -> '			+  convert(varchar, isnull(S.[SUMMABLE_NO_CLM_RBT],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_NO_CLM_RBT_USD],0)							<> isnull(S.[SUMMABLE_NO_CLM_RBT_USD],0)					THEN CHAR(13)+CHAR(10)+'SUMMABLE_NO_CLM_RBT_USD:'		+ convert(varchar, isnull(T.[SUMMABLE_NO_CLM_RBT_USD],0), 1) + ' -> '		+  convert(varchar, isnull(S.[SUMMABLE_NO_CLM_RBT_USD],0), 1) ELSE '' END   		
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT] ,0)						<> isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT],0)					THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_NO_CLM_RBT:'		+ convert(varchar, isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT],0), 1) + ' -> '		+  convert(varchar, isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0)						<> isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0)				THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_NO_CLM_RBT_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_funds_withheld_premium],0)					<> isnull(S.[SUMMABLE_funds_withheld_premium],0)				THEN CHAR(13)+CHAR(10)+'SUMMABLE_funds_withheld_premium:' + convert(varchar, isnull(T.[SUMMABLE_funds_withheld_premium],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_funds_withheld_premium],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_funds_withheld_premium_USD],0)				<> isnull(S.[SUMMABLE_funds_withheld_premium_USD],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_funds_withheld_premium_USD:' + convert(varchar, isnull(T.[SUMMABLE_funds_withheld_premium_USD],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_funds_withheld_premium_USD],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_funds_released_premium],0)					<> isnull(S.[SUMMABLE_funds_released_premium],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_funds_released_premium:' + convert(varchar, isnull(T.[SUMMABLE_funds_released_premium],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_funds_released_premium],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_funds_released_premium_USD],0)				<> isnull(S.[SUMMABLE_funds_released_premium_USD],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_funds_released_premium_USD:' + convert(varchar, isnull(T.[SUMMABLE_funds_released_premium_USD],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_funds_released_premium_USD],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_funds_withheld_losses],0)						<> isnull(S.[SUMMABLE_funds_withheld_losses],0)				THEN CHAR(13)+CHAR(10)+'SUMMABLE_funds_withheld_losses:' + convert(varchar, isnull(T.[SUMMABLE_funds_withheld_losses],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_funds_withheld_losses],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_funds_withheld_losses_USD],0)					<> isnull(S.[SUMMABLE_funds_withheld_losses_USD],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_funds_withheld_losses_USD:' + convert(varchar, isnull(T.[SUMMABLE_funds_withheld_losses_USD],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_funds_withheld_losses_USD],0), 1) ELSE '' END 
--					+ CASE WHEN ISNULL(T.[SUMMABLE_funds_released_losses],0)					<> isnull(S.[SUMMABLE_funds_released_losses],0)				THEN CHAR(13)+CHAR(10)+'SUMMABLE_funds_released_losses:' + convert(varchar, isnull(T.[SUMMABLE_funds_released_losses],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_funds_released_losses],0), 1) ELSE '' END 
--					+ CASE WHEN ISNULL(T.[SUMMABLE_funds_released_losses_USD],0)				<> isnull(S.[SUMMABLE_funds_released_losses_USD],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_funds_released_losses_USD:' + convert(varchar, isnull(T.[SUMMABLE_funds_released_losses_USD],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_funds_released_losses_USD],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_deferred_withheld],0)							<> isnull(S.[SUMMABLE_deferred_withheld],0)					THEN CHAR(13)+CHAR(10)+'SUMMABLE_deferred_withheld:' + convert(varchar, isnull(T.[SUMMABLE_deferred_withheld],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_deferred_withheld],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_deferred_withheld_USD],0)						<> isnull(S.[SUMMABLE_deferred_withheld_USD],0)				THEN CHAR(13)+CHAR(10)+'SUMMABLE_deferred_withheld_USD:' + convert(varchar, isnull(T.[SUMMABLE_deferred_withheld_USD],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_deferred_withheld_USD],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_deferred_released],0)						<> isnull(S.[SUMMABLE_deferred_released],0)					THEN CHAR(13)+CHAR(10)+'SUMMABLE_deferred_released:' + convert(varchar, isnull(T.[SUMMABLE_deferred_released],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_deferred_released],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_deferred_released_USD],0)					<> isnull(S.[SUMMABLE_deferred_released_USD],0)				THEN CHAR(13)+CHAR(10)+'SUMMABLE_deferred_released_USD:' + convert(varchar, isnull(T.[SUMMABLE_deferred_released_USD],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_deferred_released_USD],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_CEDED_funds_withheld_premium],0)				<> isnull(S.[SUMMABLE_CEDED_funds_withheld_premium],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_funds_withheld_premium:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_funds_withheld_premium],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_CEDED_funds_withheld_premium],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_CEDED_funds_withheld_premium_USD],0)			<> isnull(S.[SUMMABLE_CEDED_funds_withheld_premium_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_funds_withheld_premium_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_funds_withheld_premium_USD],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_CEDED_funds_withheld_premium_USD],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_CEDED_funds_released_premium],0)				<> isnull(S.[SUMMABLE_CEDED_funds_released_premium],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_funds_released_premium:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_funds_released_premium],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_CEDED_funds_released_premium],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_CEDED_funds_released_premium_USD],0)			<> isnull(S.[SUMMABLE_CEDED_funds_released_premium_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_funds_released_premium_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_funds_released_premium_USD],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_CEDED_funds_released_premium_USD],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_CEDED_funds_withheld_losses],0)				<> isnull(S.[SUMMABLE_CEDED_funds_withheld_losses],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_funds_withheld_losses:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_funds_withheld_losses],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_CEDED_funds_withheld_losses],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_CEDED_funds_withheld_losses_USD],0)			<> isnull(S.[SUMMABLE_CEDED_funds_withheld_losses_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_funds_withheld_losses_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_funds_withheld_losses_USD],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_CEDED_funds_withheld_losses_USD],0), 1) ELSE '' END 
--					+ CASE WHEN ISNULL(T.[SUMMABLE_CEDED_funds_released_losses],0)				<> isnull(S.[SUMMABLE_CEDED_funds_released_losses],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_funds_released_losses:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_funds_released_losses],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_CEDED_funds_released_losses],0), 1) ELSE '' END 
--					+ CASE WHEN ISNULL(T.[SUMMABLE_CEDED_funds_released_losses_USD],0)			<> isnull(S.[SUMMABLE_CEDED_funds_released_losses_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_funds_released_losses_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_funds_released_losses_USD],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_CEDED_funds_released_losses_USD],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_CEDED_deferred_withheld],0)					<> isnull(S.[SUMMABLE_CEDED_deferred_withheld],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_deferred_withheld:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_deferred_withheld],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_CEDED_deferred_withheld],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_CEDED_deferred_withheld_USD],0)				<> isnull(S.[SUMMABLE_CEDED_deferred_withheld_USD],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_deferred_withheld_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_deferred_withheld_USD],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_CEDED_deferred_withheld_USD],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_CEDED_deferred_released],0)					<> isnull(S.[SUMMABLE_CEDED_deferred_released],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_deferred_released:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_deferred_released],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_CEDED_deferred_released],0), 1) ELSE '' END 
					+ CASE WHEN ISNULL(T.[SUMMABLE_CEDED_deferred_released_USD],0)				<> isnull(S.[SUMMABLE_CEDED_deferred_released_USD],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_deferred_released_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_deferred_released_USD],0), 1) + ' -> '	+  convert(varchar, isnull(S.[SUMMABLE_CEDED_deferred_released_USD],0), 1) ELSE '' END 

		when NOT MATCHED BY SOURCE AND  T.reg_Date >= @CURRENT_REG_DATE AND EXISTS (SELECT 1 FROM #base_key BK WHERE bk.CONTRACT_NBR=T.CONTRACT_NBR)
			THEN DELETE
		when NOT MATCHED BY SOURCE AND  T.reg_Date < @CURRENT_REG_DATE
		THEN 	UPDATE  SET T.[MATCH_SOURCE_FLAG]	= IIF( EXISTS (SELECT 1 FROM #base_key BK WHERE bk.CONTRACT_NBR=T.CONTRACT_NBR), 0,1),
							T.[Unmatched_Fields]	= IIF( EXISTS (SELECT 1 FROM #base_key BK WHERE bk.CONTRACT_NBR=T.CONTRACT_NBR),'Row no longer exists in source','Not updated this load')	
		WHEN NOT MATCHED BY TARGET 
		THEN INSERT  ([TREATY_NBR]    ,[UNDERWRITING_YEAR]  , [CONTRACT_NBR]   ,ceded_ContracT_NBR    ,[TIRS_ORIG_CURR_CD]   ,  [TIRS_ORIG_CURR_NAME] ,		[lob_name]   ,actuariallob		,topside_reg_date	 ,  [reg_date] ,   [Financial_lOB],  [T7_code],  [T8_code],   [T9_code],  [InsurerCode],   [aslob] ,  [CLMS_PROCSS_CLM_DEPT] ,  ICP_CEDED_FLG , [TIRS_UW_ASSM_CEDED_NAME] ,  [SUMMABLE_WRTN_PREM_ALL_DOC_TYPES]     ,[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD] ,[SUMMABLE_WRTN_PREM_No_Claims_Rebate] ,  [SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD] ,  [SUMMABLE_WRTN_PREM_Reinstatement_Premium] ,  [SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD] ,  [SUMMABLE_UEPR] , [SUMMABLE_DAC] ,  [SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES] ,  [SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD] ,  [SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate] ,  [SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD] ,  [SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium] ,  [SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD] ,  [SUMMABLE_CEDED_UEPR] ,  [SUMMABLE_CEDED_DAC] ,  [Blended_Rate], SUMMABLE_UEPR_USD   ,   SUMMABLE_CEDED_UEPR_USD,   SUMMABLE_DAC_USD,   SUMMABLE_CEDED_DAC_USD,	   [SUMMABLE_Brokerage],  [SUMMABLE_Brokerage_USD],  [SUMMABLE_Commission],  [SUMMABLE_Commission_USD],  [SUMMABLE_tax_nonrefund],  [SUMMABLE_tax_nonrefund_USD],  [SUMMABLE_tax_on_prem],  [SUMMABLE_tax_on_prem_USD],  [SUMMABLE_Tax_refund],  [SUMMABLE_Tax_refund_USD],		SUMMABLE_CEDED_Brokerage ,  SUMMABLE_CEDED_Brokerage_USD ,  SUMMABLE_CEDED_Commission ,  SUMMABLE_CEDED_Commission_USD ,  SUMMABLE_CEDED_tax_nonrefund ,  SUMMABLE_CEDED_tax_nonrefund_USD ,  SUMMABLE_CEDED_tax_on_prem ,  SUMMABLE_CEDED_tax_on_prem_USD ,  SUMMABLE_CEDED_Tax_refund ,  SUMMABLE_CEDED_Tax_refund_USD ,	  RPT_OFC_NM,     [MBU],  [L01],  [L02],   [L03],   [L04],   [L06],[L07],   [L10], [GD1]    ,[RPTCURR1_CD],      [RPTCURR2_CD],   RPTCURR1 ,  RPTCURR2, [SOURCE],MATCH_SOURCE_FLAG,AdjustmentType,[unmatched_fields],solvency_II_regulatory_key,Summable_Profit_Commission_Paid ,Summable_Profit_Commission_Paid_USD ,Summable_CEDED_Profit_Commission_Paid ,Summable_CEDED_Profit_Commission_Paid_USD ,Summable_Sliding_Scale_Commission ,Summable_Sliding_Scale_Commission_USD ,Summable_CEDED_Sliding_Scale_Commission ,Summable_CEDED_Sliding_Scale_Commission_USD ,Summable_Overrider_Commission	 ,Summable_Overrider_Commission_USD ,Summable_CEDED_Overrider_Commission ,Summable_CEDED_Overrider_Commission_USD ,Summable_Provisional_Commission ,Summable_Provisional_Commission_USD ,Summable_CEDED_Provisional_Commission ,Summable_CEDED_Provisional_Commission_USD ,Summable_Deferred_Commission ,Summable_Deferred_Commission_USD ,Summable_CEDED_Deferred_Commission ,Summable_CEDED_Deferred_Commission_USD, SUMMABLE_int_funds_gross,SUMMABLE_int_funds_gross_USD,SUMMABLE_CEDED_int_funds_gross,SUMMABLE_CEDED_int_funds_gross_USD,SUMMABLE_int_funds_wth,SUMMABLE_int_funds_wth_USD,SUMMABLE_CEDED_int_funds_wth,SUMMABLE_CEDED_int_funds_wth_USD, [SUMMABLE_fire_prevent_fund],[SUMMABLE_fire_prevent_fund_USD],[SUMMABLE_CEDED_fire_prevent_fund],[SUMMABLE_CEDED_fire_prevent_fund_USD],[SUMMABLE_xch_diff],[SUMMABLE_xch_diff_USD],[SUMMABLE_CEDED_xch_diff],[SUMMABLE_CEDED_xch_diff_USD]  
		,[SUMMABLE_NO_CLM_RBT],[SUMMABLE_NO_CLM_RBT_USD],[SUMMABLE_CEDED_NO_CLM_RBT],[SUMMABLE_CEDED_NO_CLM_RBT_USD] 
		,[SUMMABLE_UEPR_RPT_CURR1],[SUMMABLE_UEPR_RPT_CURR2],[SUMMABLE_DAC_RPT_CURR1],[SUMMABLE_DAC_RPT_CURR2],SUMMABLE_funds_withheld_premium, SUMMABLE_funds_withheld_premium_USD, SUMMABLE_funds_released_premium, SUMMABLE_funds_released_premium_USD, SUMMABLE_funds_withheld_losses, SUMMABLE_funds_withheld_losses_USD, /*SUMMABLE_funds_released_losses, SUMMABLE_funds_released_losses_USD,*/ SUMMABLE_deferred_withheld, SUMMABLE_deferred_withheld_USD, SUMMABLE_deferred_released, SUMMABLE_deferred_released_USD

		)
		VALUES  (	S.[TREATY_NBR] , S.[UNDERWRITING_YEAR] ,S.[CONTRACT_NBR] ,S.ceded_ContracT_NBR  ,S.[TIRS_ORIG_CURR_CD] ,S.[TIRS_ORIG_CURR_NAME] ,	  S.[lob_name]   ,S.[actuariallob]  ,topside_reg_date    ,S.[reg_date] , S.[Financial_lOB],S.[T7_Code],S.[T8_Code], S.[T9_code],S.[InsurerCode], S.[aslob] ,S.[CLMS_PROCSS_CLM_DEPT] ,S.ICP_CEDED_FLG ,S.[TIRS_UW_ASSM_CEDED_NAME] ,S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES] ,S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD] ,S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate] ,S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD] ,S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium] ,S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD] ,S.[SUMMABLE_UEPR],S.[SUMMABLE_DAC] ,S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES] ,S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD] ,S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate] ,S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD] ,S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium] ,S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD] ,S.[SUMMABLE_CEDED_UEPR] ,S.[SUMMABLE_CEDED_DAC] ,S.[Blended_Rate], S.SUMMABLE_UEPR_USD , S.SUMMABLE_CEDED_UEPR_USD, S.SUMMABLE_DAC_USD, S.SUMMABLE_CEDED_DAC_USD,  S.[SUMMABLE_Brokerage],S.[SUMMABLE_Brokerage_USD],S.[SUMMABLE_Commission],S.[SUMMABLE_Commission_USD],S.[SUMMABLE_tax_nonrefund],S.[SUMMABLE_tax_nonrefund_USD],S.[SUMMABLE_tax_on_prem],S.[SUMMABLE_tax_on_prem_USD],S.[SUMMABLE_Tax_refund],S.[SUMMABLE_Tax_refund_USD]  , S.SUMMABLE_CEDED_Brokerage ,S.SUMMABLE_CEDED_Brokerage_USD ,S.SUMMABLE_CEDED_Commission ,S.SUMMABLE_CEDED_Commission_USD ,S.SUMMABLE_CEDED_tax_nonrefund ,S.SUMMABLE_CEDED_tax_nonrefund_USD ,S.SUMMABLE_CEDED_tax_on_prem ,S.SUMMABLE_CEDED_tax_on_prem_USD ,S.SUMMABLE_CEDED_Tax_refund ,S.SUMMABLE_CEDED_Tax_refund_USD ,	S.RPT_OFF_NAME, S.[MBU],S.[L01],S.[L02], S.[L03], S.[L04], S.[L06],S.[L07], S.[L10], S.[GD1]  ,S.[RPTCURR1_CD],  S.[RPTCURR2_CD], S.RPTCURR1 ,S.RPTCURR2, [Source],
		case when  S.reg_Date =  @CURRENT_REG_DATE then 1 else 0 end		
		,AdjustmentType,case when  S.reg_Date =  @CURRENT_REG_DATE then '' else 'Row was added for Reg Date that is not current: '+ CONVERT(VARCHAR(10), @CURRENT_REG_DATE, 111) end
		,solvency_II_regulatory_key ,S.Summable_Profit_Commission_Paid ,S.Summable_Profit_Commission_Paid_USD ,S.Summable_CEDED_Profit_Commission_Paid ,S.Summable_CEDED_Profit_Commission_Paid_USD ,S.Summable_Sliding_Scale_Commission ,S.Summable_Sliding_Scale_Commission_USD ,S.Summable_CEDED_Sliding_Scale_Commission ,S.Summable_CEDED_Sliding_Scale_Commission_USD ,S.Summable_Overrider_Commission	 ,S.Summable_Overrider_Commission_USD ,S.Summable_CEDED_Overrider_Commission ,S.Summable_CEDED_Overrider_Commission_USD ,S.Summable_Provisional_Commission ,S.Summable_Provisional_Commission_USD ,S.Summable_CEDED_Provisional_Commission ,S.Summable_CEDED_Provisional_Commission_USD ,S.Summable_Deferred_Commission ,S.Summable_Deferred_Commission_USD ,S.Summable_CEDED_Deferred_Commission ,S.Summable_CEDED_Deferred_Commission_USD, S.SUMMABLE_int_funds_gross,S.SUMMABLE_int_funds_gross_USD,S.SUMMABLE_CEDED_int_funds_gross,S.SUMMABLE_CEDED_int_funds_gross_USD,S.SUMMABLE_int_funds_wth,S.SUMMABLE_int_funds_wth_USD,S.SUMMABLE_CEDED_int_funds_wth,S.SUMMABLE_CEDED_int_funds_wth_USD,S.[SUMMABLE_fire_prevent_fund],S.[SUMMABLE_fire_prevent_fund_USD],S.[SUMMABLE_CEDED_fire_prevent_fund],S.[SUMMABLE_CEDED_fire_prevent_fund_USD],S.[SUMMABLE_xch_diff],S.[SUMMABLE_xch_diff_USD],S.[SUMMABLE_CEDED_xch_diff],S.[SUMMABLE_CEDED_xch_diff_USD]
		,S.[SUMMABLE_NO_CLM_RBT],S.[SUMMABLE_NO_CLM_RBT_USD],S.[SUMMABLE_CEDED_NO_CLM_RBT],S.[SUMMABLE_CEDED_NO_CLM_RBT_USD] 
		,S.[SUMMABLE_UEPR_RPT_CURR1],S.[SUMMABLE_UEPR_RPT_CURR2],S.[SUMMABLE_DAC_RPT_CURR1],S.[SUMMABLE_DAC_RPT_CURR2],SUMMABLE_funds_withheld_premium, SUMMABLE_funds_withheld_premium_USD, SUMMABLE_funds_released_premium, SUMMABLE_funds_released_premium_USD, SUMMABLE_funds_withheld_losses, SUMMABLE_funds_withheld_losses_USD, /*SUMMABLE_funds_released_losses, SUMMABLE_funds_released_losses_USD,*/ SUMMABLE_deferred_withheld, SUMMABLE_deferred_withheld_USD, SUMMABLE_deferred_released, SUMMABLE_deferred_released_USD
		);



		DROP TABLE #base_key
		DROP TABLE #UEPR_PREP
		DROP TABLE #UEPR_PREP2
		DROP TABLE #UEPR_PREP3
		DROP TABLE #SUM_DR	
		DROP TABLE #underwriting_load
		DROP TABLE #A2
		DROP TABLE #accounting_periods
		DROP TABLE #TOPSIDES
		DROP TABLE #acct_doc
		DROP TABLE #LGC
		

		DELETE FROM EDW_PREPROD.dbo.T_CODE_HISTORY  WHERE id IN (
		SELECT ID FROM EDW_PREPROD.dbo.T_CODE_HISTORY  T WHERE NOT EXISTS (SELECT 1 FROM EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING_OLD U WHERE U.CONTRACT_NBR=T.Contract_NBR AND U.lob_name=T.lob_name)
															AND NOT  exists (SELECT 1 FROM EDW_PREPROD.dbo.RS_TIRS_CLAIMS_OLD U WHERE U.CONTRACT_NBR=T.Contract_NBR AND U.lob_name=T.lob_name)
															AND NOT  exists (SELECT 1 FROM EDW_PREPROD.dbo.RS_TIRS_CLAIMS_INFORMATIONAL U WHERE U.CONTRACT_NBR=T.Contract_NBR AND U.lob_name=T.lob_name)
		);

		DELETE FROM EDW_PREPROD..TIRS_Contract_Earning_Rates 
		WHERE Unmatched_Fields ='Row no longer exists in source'
		AND NOT EXISTS (SELECT 1 FROM EDW_PREPROD..RS_TIRS_UNDERWRITING_OLD U WHERE U.CONTRACT_NBR=TIRS_Contract_Earning_Rates.Contract_NBR)
		AND NOT EXISTS (SELECT 1 FROM EDW_PREPROD..RS_TIRS_CLAIMS_OLD U WHERE U.CONTRACT_NBR=TIRS_Contract_Earning_Rates.Contract_NBR)



		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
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

