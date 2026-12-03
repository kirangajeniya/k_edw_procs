-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_populate_RS_TIRS_UNDERWRITING_SUN4


CREATE PROCEDURE dbo.usp_populate_RS_TIRS_UNDERWRITING_SUN4
AS 
BEGIN	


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
						inner join SRC_TIRS_DB.dbo.acct_doc ad on ab.doc_key = ad.doc_key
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
		inner join SRC_TIRS_DB.dbo.acct_doc ad on ab.doc_key = ad.doc_key
		left outer join SRC_TIRS_DB.dbo.trty_master ceded_tm on ceded_tm.trty_key = ad.Ceded_trty_key
		left outer join SRC_TIRS_DB.dbo.xrf_doc_type DC on AD.doc_type_cd=DC.doc_type_cd
		LEFT outer join SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = ab.pr_cls_cd
		WHERE RTRIM(LTRIM(DC.desc_txt)) in ('Unearned Prem Auto Calc','Adjustment','Reported','Deposit','Cancellation' ,'Correction')
		and ad.status_flg  = 'P'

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
						inner join SRC_TIRS_DB.dbo.acct_doc ad on ab.doc_key = ad.doc_key
						left outer join SRC_TIRS_DB.dbo.xrf_doc_type DC on AD.doc_type_cd=DC.doc_type_cd
						LEFT outer join SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = ab.pr_cls_cd
						WHERE RTRIM(LTRIM(DC.desc_txt)) <>'Unearned Prem Auto Calc'
						and ad.status_flg  = 'P'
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
						inner join SRC_TIRS_DB.dbo.acct_doc ad on ab.doc_key = ad.doc_key
						left outer join SRC_TIRS_DB.dbo.xrf_doc_type DC on AD.doc_type_cd=DC.doc_type_cd
						LEFT outer join SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = ab.pr_cls_cd
						LEFT outer join SRC_TIRS_DB.dbo.xrf_curr_cds AS xt ON ad.curr_cd = xt.curr_cd AND cast(isnull(ad.reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime) = xt.xch_rt_dt
						WHERE RTRIM(LTRIM(DC.desc_txt)) <>'Unearned Prem Auto Calc'
						and  ad.status_flg  = 'P'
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
			SUM(isnull(AB.xch_diff* xt.xch_rt,0))																	as SUMMABLE_xch_diff_USD


			FROM  				
			src_tirs_db.dbo.acct_byline ab
			inner join SRC_TIRS_DB.dbo.acct_doc ad on ab.doc_key = ad.doc_key
			left outer join SRC_TIRS_DB.dbo.xrf_doc_type DC on AD.doc_type_cd=DC.doc_type_cd
			LEFT outer join SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = ab.pr_cls_cd
			LEFT outer join SRC_TIRS_DB.dbo.xrf_curr_cds AS xt ON ad.curr_cd = xt.curr_cd AND cast(isnull(ad.reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime) = xt.xch_rt_dt
			where ad.status_flg  = 'P'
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
		ROW_NUMBER() OVER(PARTITION BY BK.CONTRACT_NBR,BK.assumed_ceded_flg, BK.TIRS_ORIG_CURR_CD,BK.LOB_NAME  ORDER BY US.reg_date ) AS Row,  -- row num for calculating UEPR, this must include LOB 
		RANK() OVER(PARTITION BY BK.CONTRACT_NBR,BK.assumed_ceded_flg,BK.TIRS_ORIG_CURR_CD ORDER BY BK.reg_date ) as Row_Rate
		into #A2
		from #base_Key BK 
		LEFT JOIN UEPR_SUMMABLE US on BK.CONTRACT_NBR=US.CONTRACT_NBR and Bk.assumed_ceded_flg=US.assumed_ceded_flg and BK.LOB_NAME=US.LOB_NAME  and BK.TIRS_ORIG_CURR_CD=US.TIRS_ORIG_CURR_CD and BK.reg_date=US.reg_date
		LEFT JOIN Monthly_WP MP on BK.CONTRACT_NBR=MP.CONTRACT_NBR and Bk.assumed_ceded_flg=MP.assumed_ceded_flg and BK.LOB_NAME=MP.LOB_NAME   and BK.TIRS_ORIG_CURR_CD=MP.TIRS_ORIG_CURR_CD and BK.reg_date=MP.reg_date


		CREATE clustered INDEX PIndex
		ON #A2 (CONTRACT_NBR,assumed_ceded_flg, TIRS_ORIG_CURR_CD,LOB_NAME)

		SELECT P2.accounting_period_date as reg_date, isnull(P1.accounting_period_close_date+1,'') Accounting_Start_Date, P2.accounting_period_close_date as Accounting_End_Date 
		into #accounting_periods FROM Insight.dbo.accounting_periods P2 left join
		Insight.dbo.accounting_periods P1 on P2.accounting_period_key =P1.accounting_period_key+1;


		;with underwriting_load as (
		SELECT 
		B.TREATY_NBR, B.UNDERWRITING_YEAR , B.ceded_contract_NBR,  cast(B.CONTRACT_NBR as varchar (25)) as CONTRACT_NBR,	B.TIRS_ORIG_CURR_CD, B.TIRS_ORIG_CURR_NAME ,B.lob_name, B.reg_date,
		B.solvency_II_regulatory_key,
		aslob --, CLMS_PROCSS_CLM_DEPT
		, CASE assumed_ceded_flg when 'C' then 'Ceded' when 'A' then 'Assumed' end  as TIRS_UW_ASSM_CEDED_NAME,
		
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else Running_Total_UEPR END,0) as MONEY ) AS Running_Total_UEPR ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else Running_Total_DAC END,0)  as MONEY ) AS Running_Total_DAC ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else B.Running_Total_UEPR * BR.Blended_Rate END,0) as MONEY )  AS Running_Total_UEPR_USD ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else B.Running_Total_DAC * BR.Blended_Rate END,0) as MONEY )  AS Running_Total_DAC_USD ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else Running_Total_WRTN_PREM_USD END,0) as MONEY )  AS Running_Total_WRTN_PREM_USD ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else Running_Total_WRTN_PREM END,0) as MONEY )  AS Running_Total_WRTN_PREM ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else SUMMABLE_WRTN_PREM END,0) as MONEY )  AS SUMMABLE_WRTN_PREM_ALL_DOC_TYPES ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else SUMMABLE_WRTN_PREM_USD END,0)  as MONEY ) AS SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else [SUMMABLE_WRTN_PREM_No_Claims_Rebate] END,0)  as MONEY ) AS [SUMMABLE_WRTN_PREM_No_Claims_Rebate] ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else [SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD] END,0)  as MONEY ) AS [SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD] ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else [SUMMABLE_WRTN_PREM_Reinstatement_Premium] END,0)  as MONEY ) AS [SUMMABLE_WRTN_PREM_Reinstatement_Premium] ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else [SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD] END,0) as MONEY )  AS [SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD] ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else SUMMABLE_UEPR END,0)  as MONEY ) AS SUMMABLE_UEPR ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then 0	else SUMMABLE_DAC END,0)  as MONEY ) AS SUMMABLE_DAC ,

		CAST ($0  as MONEY ) as SUMMABLE_UEPR_USD,
		CAST ($0  as MONEY ) as SUMMABLE_DAC_USD,
		
		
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





		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then Running_Total_UEPR								else 0 END,0)as MONEY )  AS Running_Total_CEDED_UEPR ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then Running_Total_DAC								else 0 END,0)as MONEY )  AS Running_Total_CEDED_DAC ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then B.Running_Total_UEPR * BR.Blended_Rate			else 0 END,0)as MONEY )  AS Running_Total_CEDED_UEPR_USD ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then B.Running_Total_DAC * BR.Blended_Rate			else 0 END,0)as MONEY )  AS Running_Total_CEDED_DAC_USD ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then Running_Total_WRTN_PREM_USD						else 0 END,0)as MONEY )  AS Running_Total_CEDED_WRTN_PREM_USD ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then Running_Total_WRTN_PREM							else 0 END,0)as MONEY )  AS Running_Total_CEDED_WRTN_PREM ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_WRTN_PREM								else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_WRTN_PREM_USD							else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then [SUMMABLE_WRTN_PREM_No_Claims_Rebate]			else 0 END,0)as MONEY ) AS [SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate] ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then [SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD]		else 0 END,0)as MONEY ) AS [SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD] ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then [SUMMABLE_WRTN_PREM_Reinstatement_Premium]		else 0 END,0)as MONEY ) AS [SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium] ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then [SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD]	else 0 END,0)as MONEY ) AS [SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD] ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_UEPR									else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_UEPR ,
		CAST (isnull(CASE  B.assumed_ceded_flg  WHEN 'C' then SUMMABLE_DAC									else 0 END,0)as MONEY ) AS SUMMABLE_CEDED_DAC ,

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


		CAST (Blended_Rate as DECIMAL(18,12))  as Blended_Rate
			FROM #A2 B
		cross apply 
			(SELECT 
			 isnull(CAST ((cast(SUM(BB.SUMMABLE_WRTN_PREM_USD)AS decimal(18,7)) / cast(nullif(SUM (BB.SUMMABLE_WRTN_PREM),0)as decimal(18,7)) )as decimal(18,12)),1) as Blended_Rate
			FROM 
			 #A2 as BB
			 where BB.Row_Rate <= B.Row_Rate
			 and  BB.CONTRACT_NBR=B.CONTRACT_NBR
			 and BB.assumed_ceded_flg= B.assumed_ceded_flg
			 and BB.TIRS_ORIG_CURR_CD=B.TIRS_ORIG_CURR_CD
			) as BR
		cross apply 
			(SELECT 
			SUM(RT.SUMMABLE_WRTN_PREM_USD) as Running_Total_WRTN_PREM_USD ,
			SUM (RT.SUMMABLE_WRTN_PREM) as Running_Total_WRTN_PREM
			FROM 
			 #A2 as RT
			 where RT.Row_Rate <= B.Row_Rate
			and RT.CONTRACT_NBR=B.CONTRACT_NBR
			and RT.assumed_ceded_flg= B.assumed_ceded_flg
			and RT.LOB_NAME=B.LOB_NAME
			and RT.TIRS_ORIG_CURR_CD=B.TIRS_ORIG_CURR_CD
			) as RT
	--	order by  B.CONTRACT_NBR,B.TIRS_ORIG_CURR_CD,B.LOB_NAME, B.reg_date
		)


		, TIRS_ACCONTING_PERIOD_T2_Code as
		(
			SELECT H.contract_NBR,H.RPT_OFF_NAME, CLMS_PROCSS_CLM_DEPT, TIM.[InsurerCode], H.lob_name, T2_code, H.T7_CODE, [T8_CODE],[T9_CODE], P.Reg_Date
			,[MBU],[L01],[L02],[L03],[L06],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD]
			  FROM  #accounting_periods P 
			inner join edw_preprod.dbo.T_Code_history H on P.Accounting_End_Date > H.START_DATE and P.Accounting_End_Date < H.end_date
			left join edw_staging..[TIRS_InsurerCodeMapping] TIM on H.RPT_OFF_NAME= TIM.[rpt_ofc_nm]
		)

	

		SELECT U.* 
		,ROW_NUMBER() OVER(PARTITION BY U.CONTRACT_NBR,U.TIRS_UW_ASSM_CEDED_NAME, U.TIRS_ORIG_CURR_CD,U.lob_name ORDER BY U.reg_date) AS Row 
		, cast ('TIRS'as varchar(20)) COLLATE Latin1_General_CI_AI as [Source], cast('N/A' as varchar(20)) COLLATE Latin1_General_CI_AI as AdjustmentType,
		 H.t2_code as financial_lob,h.T7_CODE, H.T8_code,H.T9_CODE, H.InsurerCode, h.CLMS_PROCSS_CLM_DEPT,H.RPT_OFF_NAME
		 ,[MBU],[L01],[L02],[L03],[L06],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD] 
		 --, RPTCURR1 = CAST(ROrig.EXCHANGE_RATE * (1/NULLIF(RT1.EXCHANGE_RATE,0))  AS FLOAT)
		 --, RPTCURR2=  CAST(ROrig.EXCHANGE_RATE * (1/NULLIF(RT2.EXCHANGE_RATE,0))  AS FLOAT)
		 , RPTCURR1 = CAST( iif (R.K1CURRENCY_CODE='USD',1, ROrig.RATE) * (1/NULLIF(RT1.RATE,0))  AS FLOAT)
		 , RPTCURR2=  CAST( IIF (R.K1CURRENCY_CODE='USD',1, ROrig.RATE) * (1/NULLIF(RT2.RATE,0))  AS FLOAT)
		into #underwriting_load 
		from underwriting_load U
		left join TIRS_ACCONTING_PERIOD_T2_Code H 
		on	U.contract_nbr=	H.contract_nbr 
		and U.reg_date	  =	H.Reg_date
		and U.lob_name	  =	H.lob_name
		LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE R ON U.TIRS_ORIG_CURR_CD COLLATE DATABASE_DEFAULT =R.TIRS_CURRENCY_CODE COLLATE DATABASE_DEFAULT AND R.K1PERIOD_OF_TIME =U.reg_date
		OUTER APPLY (SELECT TOP 1 * FROM  SRC_SUN_DB.dbo.SSRFCNV Rorig WHERE Rorig.sun_DB='AWA' AND Rorig.CODE COLLATE DATABASE_DEFAULT=R.K1CURRENCY_CODE COLLATE DATABASE_DEFAULT AND Rorig.period= CAST( FORMAT( dateadd(month,-1, u.reg_date ), 'yyyy0MM', 'en-US' )  AS INT) ORDER BY Rorig.UPDATED DESC) AS Rorig
		OUTER APPLY (SELECT TOP 1 * FROM  SRC_SUN_DB.dbo.SSRFCNV RT1   WHERE RT1.sun_DB='AWA' AND RT1.CODE COLLATE DATABASE_DEFAULT=H.RPTCURR1_CD COLLATE DATABASE_DEFAULT AND RT1.period =CAST(FORMAT( dateadd(month,-1, u.reg_date ), 'yyyy0MM', 'en-US' ) AS INT) ORDER BY rt1.UPDATED DESC) AS Rt1
		OUTER APPLY (SELECT TOP 1 * FROM  SRC_SUN_DB.dbo.SSRFCNV RT2   WHERE RT2.sun_DB='AWA' AND RT2.CODE COLLATE DATABASE_DEFAULT=H.RPTCURR2_CD COLLATE DATABASE_DEFAULT AND RT2.period =CAST(FORMAT( dateadd(month,-1, u.reg_date ), 'yyyy0MM', 'en-US' ) AS INT) ORDER BY rt2.UPDATED DESC) AS Rt2
	
		--LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE ROrig ON R.K1CURRENCY_CODE COLLATE DATABASE_DEFAULT =ROrig.K1CURRENCY_CODE COLLATE DATABASE_DEFAULT AND ROrig.K1PERIOD_OF_TIME =U.reg_date AND ROrig.TIRS_CURRENCY_CODE<>ROrig.K1CURRENCY_CODE
		--LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE RT1 ON RPTCURR1_CD COLLATE DATABASE_DEFAULT =RT1.K1CURRENCY_CODE COLLATE DATABASE_DEFAULT AND RT1.K1PERIOD_OF_TIME =U.reg_date AND RT1.TIRS_CURRENCY_CODE<>RT1.K1CURRENCY_CODE
		--LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE RT2 ON RPTCURR2_CD COLLATE DATABASE_DEFAULT =RT2.K1CURRENCY_CODE COLLATE DATABASE_DEFAULT AND RT2.K1PERIOD_OF_TIME =U.reg_date AND RT2.TIRS_CURRENCY_CODE<>RT2.K1CURRENCY_CODE

		--LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RTOCUSD ON RTOCUSD.ISOCode COLLATE DATABASE_DEFAULT=R.K1CURRENCY_CODE AND RTOCUSD.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' )
		--LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1 ON RT1.ISOCode COLLATE DATABASE_DEFAULT=[RPTCURR1_CD]  AND RT1.JoinMonth=FORMAT( U.reg_date, 'yyyy/MM', 'en-US' )
		--LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT2 ON RT2.ISOCode COLLATE DATABASE_DEFAULT=[RPTCURR2_CD]  AND RT2.JoinMonth=FORMAT( U.reg_date, 'yyyy/MM', 'en-US' ) 
		order by  U.CONTRACT_NBR,TIRS_ORIG_CURR_CD,LOB_NAME, reg_date
	

	
		--SELECT U.reg_date, U.TIRS_ORIG_CURR_CD, TIRS_ORIG_CURR_NAME, R.K1CURRENCY_CODE, RPTCURR1_CD,  Rt1.K1CURRENCY_CODE,  ROrig.EXCHANGE_RATE AS orig_EXCHANGE_RATE, RT1.EXCHANGE_RATE AS rpt_EXCHANGE_RATE 
		--,RPTCURR1
		--,RPTCURR1 = CAST(ROrig.EXCHANGE_RATE * (1/NULLIF(RT1.EXCHANGE_RATE,0))  AS FLOAT)
		--,RT1.EXCHANGE_RATE
		--FROM #underwriting_load U
		--LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE R ON U.TIRS_ORIG_CURR_CD COLLATE DATABASE_DEFAULT =R.TIRS_CURRENCY_CODE COLLATE DATABASE_DEFAULT AND R.K1PERIOD_OF_TIME =U.reg_date
		--LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE ROrig ON R.K1CURRENCY_CODE COLLATE DATABASE_DEFAULT =ROrig.K1CURRENCY_CODE COLLATE DATABASE_DEFAULT AND ROrig.K1PERIOD_OF_TIME =U.reg_date AND ROrig.TIRS_CURRENCY_CODE=ROrig.K1CURRENCY_CODE
		--LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE RT1 ON RPTCURR1_CD COLLATE DATABASE_DEFAULT =RT1.K1CURRENCY_CODE COLLATE DATABASE_DEFAULT AND RT1.K1PERIOD_OF_TIME =U.reg_date AND RT1.TIRS_CURRENCY_CODE=RT1.K1CURRENCY_CODE
		--LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE RT2 ON RPTCURR2_CD COLLATE DATABASE_DEFAULT =RT2.K1CURRENCY_CODE COLLATE DATABASE_DEFAULT AND RT2.K1PERIOD_OF_TIME =U.reg_date AND RT2.TIRS_CURRENCY_CODE=RT2.K1CURRENCY_CODE
		--WHERE U.RPTCURR1_CD <> ''
		--AND U.CONTRACT_NBR='123102010'
		----AND  R.K1CURRENCY_CODE=Rt1.K1CURRENCY_CODE
		----AND RT1.EXCHANGE_RATE=0
		--ORDER BY reg_date desc
        


		ALTER TABLE #underwriting_load  alter column contract_NBR varchar(25)  collate database_default   NOT NULL   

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


		-- Same logic as above only for DAC

		SET @movement = 0
		SET @previous_total = 0

		
		UPDATE #underwriting_load
		SET   
				 @movement =  SUMMABLE_DAC_USD =   isnull(Running_Total_DAC_USD,0) - CASE WHEN [ROW] = 1 then 0 else @previous_total END 
				,@previous_total = isnull(Running_Total_DAC_USD,0)
		FROM #underwriting_load

		-- Same logic as above only for DAC

		SET @movement = 0
		SET @previous_total = 0

		
		UPDATE #underwriting_load
		SET   
				 @movement =  SUMMABLE_CEDED_DAC_USD =   isnull(Running_Total_CEDED_DAC_USD,0) - CASE WHEN [ROW] = 1 then 0 else @previous_total END 
				,@previous_total = isnull(Running_Total_CEDED_DAC_USD,0)
		FROM #underwriting_load

	


		--- ADD OPENBOX DATA
		--;with Mapping as (
		SELECT distinct plcy_SRC,RPT_OFF_NAME, DIV_NAME,SUB_DEPT_CD,PRO_RATA_XOL_NAME,TRTY_FAC_NAME,DEPT_NAME, DEPT_CD,
		 contract_NBR, Contract_Reference, actuariallob, sub_dept_name,Financial_LOB, SunBranchCode AS t7_code,SIF_OIF as T8_CODE ,t9_code, insurercode
		 ,INCEPT_DT
		 INTO #mapping
		  FROM edw_preprod.dbo.MAP_CONTRACT_EDW
		where plcy_SRC='OPENBOX'
		--)
		
	--	,openbox_Brok_Comm_Tax as (
			select TIRS_ORIG_CURR_CD COLLATE Latin1_General_CI_AI TIRS_ORIG_CURR_CD ,
			case  when coguda00.CONTRACT_REFERENCE <> '' 
			then coguda00.CONTRACT_REFERENCE 
			else coguda00.CONTRACT_NBR 
			end  AS Contract_Number, 
			substring(case  when coguda00.CONTRACT_REFERENCE <> '' 
			then coguda00.CONTRACT_REFERENCE 
			else coguda00.CONTRACT_NBR end ,1,1) AS OPENBOX,
			MAP_REGT_DT.K2PERIOD_OF_TIME AS Registration_Date, 
			--MAP_ACCT_TO_DT.K2PERIOD_OF_TIME AS Accounted_To_Date,
			--MAP_ACCT_FROM_DT.K2PERIOD_OF_TIME AS Accounted_From_Date,
			SUM(FACT_ACCT.WRTN_PREM_USD) AS WRTN_PREM_USD,
			SUM(FACT_ACCT.WRTN_PREM) AS WRTN_PREM,
			sum(FACT_ACCT.TIRS_ACCT_BRKRG_USD) AS Brokerage_USD,
			sum(FACT_ACCT.COMM_USD) AS Commission_USD, 
			sum(FACT_ACCT.PREM_TAX_USD) AS Premium_Tax_USD,

			sum(FACT_ACCT.TIRS_ACCT_BRKRG) AS Brokerage,
			sum(FACT_ACCT.COMM) AS Commission, 
			sum(FACT_ACCT.PREM_TAX) AS Premium_Tax
			INTO #openbox_Brok_Comm_Tax
			from
			EDW_PREPROD.dbo.MAP_CONTRACT_edw coguda00, 
			EDW_PREPROD.dbo.ATT_CNTRCT_SEC coguda01, 
			EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT, 
			--EDW_PREPROD.dbo.MAP_TIME MAP_ACCT_TO_DT,
			--EDW_PREPROD.dbo.MAP_TIME MAP_ACCT_FROM_DT, 
			EDW_PREPROD.WHSUSR.RS_RI_Acct FACT_ACCT,
            [EDW_PREPROD]..MAP_TIRS_ORIG_CURR  MAP_TIRS_ORIG_CURR
			WHERE
            MAP_TIRS_ORIG_CURR.BE_ID=FACT_ACCT.TIRS_ORIG_TIRS_ORIG_CURR_ and
			coguda00.START_DATE <= getdate() 
			and coguda00.END_DATE > getdate() 
			and coguda01.START_DATE <= getdate() 
			and coguda01.END_DATE > getdate() 
			and coguda01.BE_ID = coguda00.CNTRCT_SEC 
			and substring(case  when (coguda00.CONTRACT_REFERENCE <> '') 
			then coguda00.CONTRACT_REFERENCE
			else coguda00.CONTRACT_NBR end ,1,1) in ('P') 
			and FACT_ACCT.CONTRACT_OID = coguda00.BE_ID 
			--and MAP_ACCT_FROM_DT.BE_ID = FACT_ACCT.TIRS_ACCT_ACCT_FRM_DAY__O 
			and MAP_REGT_DT.BE_ID = FACT_ACCT.TIRS_ACCT_RGTN_DAY__OID
			--and MAP_ACCT_TO_DT.BE_ID = FACT_ACCT.TIRS_ACCT_ACCT_TO_DAY__OI
			group by TIRS_ORIG_CURR_CD,
			case  when coguda00.CONTRACT_REFERENCE <> '' 
			then coguda00.CONTRACT_REFERENCE 
			else coguda00.CONTRACT_NBR end , 
			substring(case  when coguda00.CONTRACT_REFERENCE <> '' 
			then coguda00.CONTRACT_REFERENCE 
			else coguda00.CONTRACT_NBR end ,1,1),
			MAP_REGT_DT.K2PERIOD_OF_TIME--,
			--MAP_ACCT_TO_DT.K2PERIOD_OF_TIME,
			--MAP_ACCT_FROM_DT.K2PERIOD_OF_TIME
	--	) 
	--	,EGL AS (
		
		SELECT E.policyNumber, E.AccountingDate ,E.OriginalCurrencyCode, yoa,businesstype,
		CAST (SUM(E.GrossWrittenPremiumUSD) as money) as GrossWrittenPremiumUSD,
		cast (SUM(E.GrossWrittenPremiumUSDUnearned) as money) as GrossWrittenPremiumUSDUnearned,
		cast (SUM(E.[TotalDeductionsUSDUNEarned]) as money) as [TotalDeductionsUSDUNEarned], 
		
		CAST (SUM(E.GrossWrittenPremiumOrig) as money) as GrossWrittenPremiumOrig,
		cast (SUM(E.GrossWrittenPremiumOrigUnearned) as money) as GrossWrittenPremiumOrigUnearned,
		cast (SUM(E.TotalDeductionsOrigUnearned) as money) as TotalDeductionsOrigUnearned
		INTO #EGL
		  from edw_preprod.lloyds.tbl_ep_gp_llyds E 
		   WHERE businesstype='Assumed'
			and PolicySource='Openbox'
		  GROUP BY E.policyNumber, E.AccountingDate ,E.OriginalCurrencyCode,yoa,businesstype

	--	)

		INSERT INTO #underwriting_load
				   ([TREATY_NBR]
				   ,[UNDERWRITING_YEAR]
				   ,[CONTRACT_NBR]
				   ,[TIRS_ORIG_CURR_CD]
				   ,[TIRS_ORIG_CURR_NAME]
				   ,[lob_name]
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
				   ,solvency_II_regulatory_key
				   ,SUMMABLE_Brokerage_USD
				   ,SUMMABLE_Commission_USD
				   ,SUMMABLE_tax_on_prem_USD

   				   ,SUMMABLE_Brokerage
				   ,SUMMABLE_Commission
				   ,SUMMABLE_tax_on_prem
				   ,RPT_OFF_NAME
				   ,[MBU],[L01],[L02],[L03], [L06],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD],[RPTCURR1] ,RPTCURR2
		
				   )    

		select 'OB' as [TREATY_NBR], E.YOA as [UNDERWRITING_YEAR], M.contract_NBR,
		E.OriginalCurrencyCode as [TIRS_ORIG_CURR_CD], E.OriginalCurrencyCode as [TIRS_ORIG_CURR_NAME], 'N/A' as lob_name, AccountingDate as [reg_date],'0' as aslob,
		CAST (SUM(E.GrossWrittenPremiumUSD) as money) as [SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],	
	--	CAST (SUM(BCT.WRTN_PREM_USD) as money) as [SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],
		cast (SUM(GrossWrittenPremiumUSDUnearned) as money) as [SUMMABLE_UEPR_USD],
		cast (SUM([TotalDeductionsUSDUNEarned]) as money) as [SUMMABLE_DAC_USD],
		
		CAST (SUM(E.GrossWrittenPremiumOrig) as money) as [SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_OLD],
	--	CAST (SUM(BCT.WRTN_PREM) as money) as [SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],
		cast (SUM(GrossWrittenPremiumOrigUnearned) as money) as [SUMMABLE_UEPR],
		cast (SUM(TotalDeductionsOrigUnearned) as money) as [SUMMABLE_DAC]


		,1 as [Blended_Rate]
		,'OPENBOX' as [SOURCE]
		,'N/A'
		,businesstype
		,M.Financial_LOB
		,M.t7_code
		,M.T8_Code
		,M.T9_code
		,M.InsurerCode
		,solII.solvency_II_regulatory_key
		,cast (SUM(BCT.Brokerage_USD) as money)		as		Brokerage_USD
		,cast (SUM(BCT.Commission_USD) as money)	as		Commission_USD
		,cast (SUM(BCT.Premium_Tax_USD) as money)	as		Premium_Tax_USD	

		,cast (SUM(BCT.Brokerage) as money)		as		Brokerage
		,cast (SUM(BCT.Commission) as money)	as		Commission
		,cast (SUM(BCT.Premium_Tax) as money)	as		Premium_Tax
		,M.RPT_OFF_NAME
		,'LSL','LYC','RIN',L3.L3,'LLON',CAST(yoa AS CHAR(4)),'OPENBOX','GBP',NULL
		--,RPTCURR1 = CAST(r.EXCHANGE_RATE *( 1/RT1.EXCHANGE_RATE) AS FLOAT) ,null
		,RPTCURR1 = CAST( iif (E.OriginalCurrencyCode='USD',1, R.RATE) *( 1/RT1.RATE) AS FLOAT) ,NULL
		  --from edw_preprod.lloyds.tbl_ep_gp_llyds E 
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
		    LEFT JOIN DM_DataStandard.TIRS.Dept_L03  l3 ON l3.rpt_ofc_nm= M.RPT_OFF_NAME COLLATE DATABASE_DEFAULT 
			AND L3.YearOfAccount=cast (E.YOA as char(4))  COLLATE DATABASE_DEFAULT
			AND L3.DIV_NAME=RTRIM(LTRIM(M.DIV_NAME))  COLLATE DATABASE_DEFAULT
			AND L3.DEPT_NAME=RTRIM(LTRIM(M.DEPT_NAME))  COLLATE DATABASE_DEFAULT
			AND l3.SUB_DEPT_NAME=RTRIM(LTRIM(M.SUB_DEPT_NAME)) COLLATE DATABASE_DEFAULT
			--LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1 ON RT1.ISOCode COLLATE DATABASE_DEFAULT='GBP' AND RT1.JoinMonth=CAST(YEAR( AccountingDate) AS CHAR(4)) +'/'+  CONVERT(varchar(2), AccountingDate, 103)
			
			OUTER APPLY (SELECT TOP 1 * FROM SRC_SUN_DB.dbo.SSRFCNV R WHERE R.sun_DB='AWA' AND R.CODE COLLATE DATABASE_DEFAULT=E.OriginalCurrencyCode COLLATE DATABASE_DEFAULT AND R.period =CAST(FORMAT( dateadd(month,-1, AccountingDate ), 'yyyy0MM', 'en-US' ) AS INT) ORDER BY R.UPDATED DESC) AS R
			OUTER APPLY (SELECT TOP 1 * FROM SRC_SUN_DB.dbo.SSRFCNV RT1 WHERE RT1.sun_DB='AWA' AND RT1.CODE COLLATE DATABASE_DEFAULT='GBP' AND RT1.period =CAST(FORMAT( dateadd(month,-1, AccountingDate ), 'yyyy0MM', 'en-US' ) AS INT) ORDER BY RT1.UPDATED DESC) AS RT1
	
			--LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE R ON  E.OriginalCurrencyCode COLLATE DATABASE_DEFAULT =R.K1CURRENCY_CODE COLLATE DATABASE_DEFAULT AND R.K1PERIOD_OF_TIME =AccountingDate AND R.TIRS_CURRENCY_CODE<>R.K1CURRENCY_CODE
			--LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE RT1 ON 'GBP' =RT1.K1CURRENCY_CODE COLLATE DATABASE_DEFAULT AND RT1.K1PERIOD_OF_TIME =AccountingDate AND RT1.TIRS_CURRENCY_CODE<>RT1.K1CURRENCY_CODE
			group by E.YOA, M.contract_NBR,AccountingDate,businesstype,M.t7_code,M.Financial_LOB,M.T8_code,M.T9_code,M.insurercode, solII.solvency_II_regulatory_key
		,L3.L3,CAST(yoa AS CHAR(4)),CAST( iif (E.OriginalCurrencyCode='USD',1, R.RATE) *( 1/RT1.RATE) AS FLOAT) ,M.RPT_OFF_NAME,E.OriginalCurrencyCode

		DROP TABLE #EGL
		DROP TABLE #Mapping
		DROP TABLE #openbox_Brok_Comm_Tax

		--- ADD TOPSIDE DATA
			INSERT INTO #underwriting_load
				   (   [TREATY_NBR]
					  ,[UNDERWRITING_YEAR]
					  ,[CONTRACT_NBR]
					  ,[TIRS_ORIG_CURR_CD]
					  ,[TIRS_ORIG_CURR_NAME]
					  ,[lob_name]
					  ,[reg_date]
					  ,[aslob]
					  ,[CLMS_PROCSS_CLM_DEPT]
					  ,[TIRS_UW_ASSM_CEDED_NAME]
					  ,[Running_Total_UEPR]
					  ,[Running_Total_DAC]
					  ,[Running_Total_UEPR_USD]
					  ,[Running_Total_DAC_USD]
					  ,[Running_Total_WRTN_PREM_USD]
					  ,[Running_Total_WRTN_PREM]
					  ,[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES]
					  ,[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD]
					  ,[SUMMABLE_WRTN_PREM_No_Claims_Rebate]
					  ,[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD]
					  ,[SUMMABLE_WRTN_PREM_Reinstatement_Premium]
					  ,[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD]
					  ,[SUMMABLE_UEPR_USD]
					  ,[Running_Total_CEDED_UEPR]
					  ,[Running_Total_CEDED_DAC]
					  ,[Running_Total_CEDED_UEPR_USD]
					  ,[Running_Total_CEDED_DAC_USD]
					  ,[Running_Total_CEDED_WRTN_PREM_USD]
					  ,[Running_Total_CEDED_WRTN_PREM]
					  ,[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES]
					  ,[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD]
					  ,[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate]
					  ,[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD]
					  ,[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium]
					  ,[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD]
					  ,[SUMMABLE_CEDED_UEPR]
					  ,[Blended_Rate]
					  ,[SUMMABLE_UEPR]
					  ,[SUMMABLE_CEDED_UEPR_USD]
					  ,[SUMMABLE_DAC_USD]
					  ,[SUMMABLE_CEDED_DAC_USD]
					  ,[Source]
					  ,[AdjustmentType]
					  ,[Financial_LOB]
					  ,[T7_CODE]
					  ,[T8_Code]
					  ,[T9_Code]
					  ,[InsurerCode]
					  ,RPT_OFF_NAME
					  ,[MBU],[L01],[L02],[L03],[L06],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD]
					  ,solvency_II_regulatory_key
					  ,[SUMMABLE_Brokerage]
					  ,[SUMMABLE_Brokerage_USD]
					  ,[SUMMABLE_Commission]
					  ,[SUMMABLE_Commission_USD]
					  ,[SUMMABLE_tax_nonrefund]
					  ,[SUMMABLE_tax_nonrefund_USD]
					  ,[SUMMABLE_tax_on_prem]
					  ,[SUMMABLE_tax_on_prem_USD]
					  ,[SUMMABLE_Tax_refund]
					  ,[SUMMABLE_Tax_refund_USD]
					  ,[SUMMABLE_CEDED_Brokerage]
					  ,[SUMMABLE_CEDED_Brokerage_USD]
					  ,[SUMMABLE_CEDED_Commission]
					  ,[SUMMABLE_CEDED_Commission_USD]
					  ,[SUMMABLE_CEDED_tax_nonrefund]
					  ,[SUMMABLE_CEDED_tax_nonrefund_USD]
					  ,[SUMMABLE_CEDED_tax_on_prem]
					  ,[SUMMABLE_CEDED_tax_on_prem_USD]
					  ,[SUMMABLE_CEDED_Tax_refund]
					  ,[SUMMABLE_CEDED_Tax_refund_USD]
					  ,[SUMMABLE_DAC]
					  ,[SUMMABLE_CEDED_DAC]
					  ,[SUMMABLE_Profit_Commission_Paid]
					  ,[SUMMABLE_Profit_Commission_Paid_USD]
					  ,[SUMMABLE_CEDED_Profit_Commission_Paid]
					  ,[SUMMABLE_CEDED_Profit_Commission_Paid_USD]
					  ,[SUMMABLE_Sliding_Scale_Commission]
					  ,[SUMMABLE_Sliding_Scale_Commission_USD]
					  ,[SUMMABLE_CEDED_Sliding_Scale_Commission]
					  ,[SUMMABLE_CEDED_Sliding_Scale_Commission_USD]
					  ,[SUMMABLE_Overrider_Commission]
					  ,[SUMMABLE_Overrider_Commission_USD]
					  ,[SUMMABLE_CEDED_Overrider_Commission]
					  ,[SUMMABLE_CEDED_Overrider_Commission_USD]
					  ,[SUMMABLE_Provisional_Commission]
					  ,[SUMMABLE_Provisional_Commission_USD]
					  ,[SUMMABLE_CEDED_Provisional_Commission]
					  ,[SUMMABLE_CEDED_Provisional_Commission_USD]
					  ,[SUMMABLE_Deferred_Commission]
					  ,[SUMMABLE_Deferred_Commission_USD]
					  ,[SUMMABLE_CEDED_Deferred_Commission]
					  ,[SUMMABLE_CEDED_Deferred_Commission_USD]
					  ,[SUMMABLE_int_funds_gross]
					  ,[SUMMABLE_int_funds_gross_USD]
					  ,[SUMMABLE_CEDED_int_funds_gross]
					  ,[SUMMABLE_CEDED_int_funds_gross_USD]
					  ,[SUMMABLE_int_funds_wth]
					  ,[SUMMABLE_int_funds_wth_USD]
					  ,[SUMMABLE_CEDED_int_funds_wth]
					  ,[SUMMABLE_CEDED_int_funds_wth_USD]
					  ,[SUMMABLE_fire_prevent_fund]
					  ,[SUMMABLE_fire_prevent_fund_USD]
					  ,[SUMMABLE_CEDED_fire_prevent_fund]
					  ,[SUMMABLE_CEDED_fire_prevent_fund_USD]
					  ,[SUMMABLE_xch_diff]
					  ,[SUMMABLE_xch_diff_USD]
					  ,[SUMMABLE_CEDED_xch_diff]
					  ,[SUMMABLE_CEDED_xch_diff_USD]
					  ,[CEDED_CONTRACT_NBR]
	
					  )

				  SELECT 
				  [TREATY_NBR]
				  ,[UNDERWRITING_YEAR]
				  ,[CONTRACT_NBR] col
				  ,[TIRS_ORIG_CURR_CD]
				  ,[TIRS_ORIG_CURR_NAME]
				  ,[lob_name]
				  ,[reg_date]
				  ,[aslob]
				  ,[CLMS_PROCSS_CLM_DEPT]
				  ,[TIRS_UW_ASSM_CEDED_NAME]
				  ,0
				  ,0
				  ,0
				  ,0
				  ,0
				  ,0
				  ,[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES]
				  ,[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD]
				  ,[SUMMABLE_WRTN_PREM_No_Claims_Rebate]
				  ,[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD]
				  ,[SUMMABLE_WRTN_PREM_Reinstatement_Premium]
				  ,[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD]
				  ,[SUMMABLE_UEPR_USD]
				  ,0
				  ,0
				  ,0
				  ,0
				  ,0
				  ,0
				  ,[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES]
				  ,[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD]
				  ,[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate]
				  ,[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD]
				  ,[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium]
				  ,[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD]
				  ,[SUMMABLE_CEDED_UEPR]
				  ,1 
				  ,[SUMMABLE_UEPR]
				  ,[SUMMABLE_CEDED_UEPR_USD]
				  ,[SUMMABLE_DAC_USD]
				  ,[SUMMABLE_CEDED_DAC_USD]
				  ,[Source]
				  ,AdjustmentType
				  ,[Financial_LOB]
				  ,[T7_CODE]
				  ,[T8_Code]
				  ,[T9_Code]
				  ,[InsurerCode]
				  ,RPT_OFC_NM
				  ,[MBU],[L01],[L02],[L03],[L06],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD]
				  ,solvency_II_regulatory_key
				  ,[SUMMABLE_Brokerage]
				  ,[SUMMABLE_Brokerage_USD]
				  ,[SUMMABLE_Commission]
				  ,[SUMMABLE_Commission_USD]
				  ,[SUMMABLE_tax_nonrefund]
				  ,[SUMMABLE_tax_nonrefund_USD]
				  ,[SUMMABLE_tax_on_prem]
				  ,[SUMMABLE_tax_on_prem_USD]
				  ,[SUMMABLE_Tax_refund]
				  ,[SUMMABLE_Tax_refund_USD]
				  ,[SUMMABLE_CEDED_Brokerage]
				  ,[SUMMABLE_CEDED_Brokerage_USD]
				  ,[SUMMABLE_CEDED_Commission]
				  ,[SUMMABLE_CEDED_Commission_USD]
				  ,[SUMMABLE_CEDED_tax_nonrefund]
				  ,[SUMMABLE_CEDED_tax_nonrefund_USD]
				  ,[SUMMABLE_CEDED_tax_on_prem]
				  ,[SUMMABLE_CEDED_tax_on_prem_USD]
				  ,[SUMMABLE_CEDED_Tax_refund]
				  ,[SUMMABLE_CEDED_Tax_refund_USD]
				  ,[SUMMABLE_DAC]
				  ,[SUMMABLE_CEDED_DAC]
				,[SUMMABLE_Profit_Commission_Paid]
				,[SUMMABLE_Profit_Commission_Paid_USD]
				,[SUMMABLE_CEDED_Profit_Commission_Paid]
				,[SUMMABLE_CEDED_Profit_Commission_Paid_USD]
				,[SUMMABLE_Sliding_Scale_Commission]
				,[SUMMABLE_Sliding_Scale_Commission_USD]
				,[SUMMABLE_CEDED_Sliding_Scale_Commission]
				,[SUMMABLE_CEDED_Sliding_Scale_Commission_USD]
				,[SUMMABLE_Overrider_Commission]
				,[SUMMABLE_Overrider_Commission_USD]
				,[SUMMABLE_CEDED_Overrider_Commission]
				,[SUMMABLE_CEDED_Overrider_Commission_USD]
				,[SUMMABLE_Provisional_Commission]
				,[SUMMABLE_Provisional_Commission_USD]
				,[SUMMABLE_CEDED_Provisional_Commission]
				,[SUMMABLE_CEDED_Provisional_Commission_USD]
				,[SUMMABLE_Deferred_Commission]
				,[SUMMABLE_Deferred_Commission_USD]
				,[SUMMABLE_CEDED_Deferred_Commission]
				,[SUMMABLE_CEDED_Deferred_Commission_USD]
				,[SUMMABLE_int_funds_gross]
				,[SUMMABLE_int_funds_gross_USD]
				,[SUMMABLE_CEDED_int_funds_gross]
				,[SUMMABLE_CEDED_int_funds_gross_USD]
				,[SUMMABLE_int_funds_wth]
				,[SUMMABLE_int_funds_wth_USD]
				,[SUMMABLE_CEDED_int_funds_wth]
				,[SUMMABLE_CEDED_int_funds_wth_USD]
				,[SUMMABLE_fire_prevent_fund]
				,[SUMMABLE_fire_prevent_fund_USD]
				,[SUMMABLE_CEDED_fire_prevent_fund]
				,[SUMMABLE_CEDED_fire_prevent_fund_USD]
				,[SUMMABLE_xch_diff]
				,[SUMMABLE_xch_diff_USD]
				,[SUMMABLE_CEDED_xch_diff]
				,[SUMMABLE_CEDED_xch_diff_USD]
				,[CEDED_CONTRACT_NBR]

				  FROM [EDW_PREPROD].[dbo].[RS_TIRS_CUTOFF_ADJUSTMENTS]
				  where  
					  [SUMMABLE_WRTN_PREM_ALL_DOC_TYPES]					<> 0 OR 
					  [SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD]				<> 0 OR 
					  [SUMMABLE_WRTN_PREM_No_Claims_Rebate]					<> 0 OR 
					  [SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD]				<> 0 OR 
					  [SUMMABLE_WRTN_PREM_Reinstatement_Premium]			<> 0 OR 
					  [SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD]		<> 0 OR 
					  [SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES]				<> 0 OR 
					  [SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD]			<> 0 OR 
					  [SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate]			<> 0 OR 
					  [SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD]		<> 0 OR 
					  [SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium]		<> 0 OR 
					  [SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD]	<> 0 OR
					  [SUMMABLE_UEPR_USD]									<> 0 OR
					  [SUMMABLE_CEDED_UEPR_USD]								<> 0 OR
					  [SUMMABLE_Brokerage]									<> 0 OR
					  [SUMMABLE_Brokerage_USD]								<> 0 OR
					  [SUMMABLE_Commission]									<> 0 OR
					  [SUMMABLE_Commission_USD]								<> 0 OR
					  [SUMMABLE_tax_nonrefund]								<> 0 OR
					  [SUMMABLE_tax_nonrefund_USD]							<> 0 OR
					  [SUMMABLE_tax_on_prem]								<> 0 OR
					  [SUMMABLE_tax_on_prem_USD]							<> 0 OR
					  [SUMMABLE_Tax_refund]									<> 0 OR
					  [SUMMABLE_Tax_refund_USD]								<> 0 OR
					  [SUMMABLE_CEDED_Brokerage]							<> 0 OR
					  [SUMMABLE_CEDED_Brokerage_USD]						<> 0 OR
					  [SUMMABLE_CEDED_Commission]							<> 0 OR
					  [SUMMABLE_CEDED_Commission_USD]						<> 0 OR
					  [SUMMABLE_CEDED_tax_nonrefund]						<> 0 OR
					  [SUMMABLE_CEDED_tax_nonrefund_USD]					<> 0 OR
					  [SUMMABLE_CEDED_tax_on_prem]							<> 0 OR
					  [SUMMABLE_CEDED_tax_on_prem_USD]						<> 0 OR
					  [SUMMABLE_CEDED_Tax_refund]							<> 0 OR
					  [SUMMABLE_CEDED_Tax_refund_USD]						<> 0 OR 
					  [SUMMABLE_UEPR]										<> 0 OR 
					  [SUMMABLE_CEDED_UEPR]									<> 0 OR 
					  [SUMMABLE_DAC]										<> 0 OR 
					  [SUMMABLE_DAC_USD]									<> 0 OR 
					  [SUMMABLE_CEDED_DAC]									<> 0 OR 
					  [SUMMABLE_CEDED_DAC_USD]								<> 0 OR
					  [SUMMABLE_Profit_Commission_Paid]						<> 0 OR
					  [SUMMABLE_Profit_Commission_Paid_USD]					<> 0 OR
					  [SUMMABLE_CEDED_Profit_Commission_Paid]				<> 0 OR
					  [SUMMABLE_CEDED_Profit_Commission_Paid_USD]			<> 0 OR
					  [SUMMABLE_Sliding_Scale_Commission]					<> 0 OR
					  [SUMMABLE_Sliding_Scale_Commission_USD]				<> 0 OR
					  [SUMMABLE_CEDED_Sliding_Scale_Commission]				<> 0 OR
					  [SUMMABLE_CEDED_Sliding_Scale_Commission_USD]			<> 0 OR
					  [SUMMABLE_Overrider_Commission]						<> 0 OR
					  [SUMMABLE_Overrider_Commission_USD]					<> 0 OR
					  [SUMMABLE_CEDED_Overrider_Commission_USD]				<> 0 OR
					  [SUMMABLE_Provisional_Commission]						<> 0 OR
					  [SUMMABLE_Provisional_Commission_USD]					<> 0 OR
					  [SUMMABLE_CEDED_Provisional_Commission]				<> 0 OR
					  [SUMMABLE_CEDED_Provisional_Commission_USD]			<> 0 OR
					  [SUMMABLE_Deferred_Commission]						<> 0 OR
					  [SUMMABLE_Deferred_Commission_USD]					<> 0 OR
					  [SUMMABLE_CEDED_Deferred_Commission]					<> 0 OR
					  [SUMMABLE_CEDED_Deferred_Commission_USD]				<> 0 OR
					  [SUMMABLE_int_funds_gross]							<> 0 OR
					  [SUMMABLE_int_funds_gross_USD]						<> 0 OR
					  [SUMMABLE_CEDED_int_funds_gross]						<> 0 OR
					  [SUMMABLE_CEDED_int_funds_gross_USD]					<> 0 OR
					  [SUMMABLE_int_funds_wth]								<> 0 OR
					  [SUMMABLE_int_funds_wth_USD]							<> 0 OR
					  [SUMMABLE_CEDED_int_funds_wth]						<> 0 OR
					  [SUMMABLE_CEDED_int_funds_wth_USD]					<> 0 OR
					  [SUMMABLE_fire_prevent_fund]							<> 0 OR
					  [SUMMABLE_fire_prevent_fund_USD]						<> 0 OR
					  [SUMMABLE_CEDED_fire_prevent_fund]					<> 0 OR
					  [SUMMABLE_CEDED_fire_prevent_fund_USD]				<> 0 OR
					  [SUMMABLE_xch_diff]									<> 0 OR
					  [SUMMABLE_xch_diff_USD]								<> 0 OR
					  [SUMMABLE_CEDED_xch_diff]								<> 0 OR
					  [SUMMABLE_CEDED_xch_diff_USD]							<> 0 OR
					  [CEDED_CONTRACT_NBR]									<> 0 
				
		DECLARE @CURRENT_REG_DATE DATETIME;

		SELECT @CURRENT_REG_DATE=   reg_date
		FROM  #accounting_periods P 
		where DATEADD(dd, DATEDIFF(dd, 0,getdate()), 0) between   
		DATEADD(dd, DATEDIFF(dd, 0,Accounting_Start_Date), 0)+1 and 	DATEADD(dd, DATEDIFF(dd, 0,Accounting_End_Date), 0)+1

		--Reset fields to compare older Reg Dates
		UPDATE EDW_PREPROD.[dbo].RS_TIRS_UNDERWRITING_SUN4 set [MATCH_SOURCE_FLAG]=1, [unmatched_fields]=''


		MERGE  EDW_PREPROD.[dbo].[RS_TIRS_UNDERWRITING_SUN4] as T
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
			OR  isnull(T.InsurerCode,'')										<> isnull(S.InsurerCode,'')
			OR  isnull(T.RPT_OFC_NM,'')											<> isnull(S.RPT_OFF_NAME,'')
			OR  isnull(T.[MBU],'')												<> isnull(S.[MBU],'')
			OR  isnull(T.[L01],'')												<> isnull(S.[L01],'')
			OR  isnull(T.[L02],'')												<> isnull(S.[L02],'')
			OR  isnull(T.[L03],'')												<> isnull(S.[L03],'')
			OR  isnull(T.[L06],'')												<> isnull(S.[L06],'')
			OR  isnull(T.[L10],'')												<> isnull(S.[L10],'')
			OR  isnull(T.[GD1],'')												<> isnull(S.[GD1],'')
			OR  isnull(T.[RPTCURR1_CD],'')										<> isnull(S.[RPTCURR1_CD],'')
			OR  isnull(T.[RPTCURR2_CD],'')										<> isnull(S.[RPTCURR2_CD],'')	

			OR  isnull( CAST(T.RPTCURR1  AS numeric(9,6)),0)					<> isnull( CAST(S.RPTCURR1  AS numeric(9,6)),0)	
			OR  isnull( CAST(T.RPTCURR2  AS numeric(9,6)),0)					<> isnull( CAST(S.RPTCURR2  AS numeric(9,6)),0)	

			OR	isnull(T.solvency_II_regulatory_key,0)							<> isnull(S.solvency_II_regulatory_key,0)
			OR  isnull(T.[CLMS_PROCSS_CLM_DEPT],'')								<> isnull(S.[CLMS_PROCSS_CLM_DEPT] ,'')	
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
		)
		THEN 
		UPDATE  SET 
				-- Update ASLOB even though it is older than this month
				
				 T.[aslob]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[aslob]												else T.[aslob] end
				,T.ceded_Contract_NBR									= case when  S.reg_Date = @CURRENT_REG_DATE then S.ceded_Contract_NBR									else T.ceded_Contract_NBR end
								
				--T.[aslob]												= S.[aslob]
				,T.Financial_LOB										= case when  S.reg_Date = @CURRENT_REG_DATE then S.Financial_LOB										else T.Financial_LOB end
				,T.t7_code												= case when  S.reg_Date = @CURRENT_REG_DATE then S.t7_code												else T.t7_code end
				,T.t8_code												= case when  S.reg_Date = @CURRENT_REG_DATE then S.t8_code												else T.t8_code end
				,T.t9_code												= case when  S.reg_Date = @CURRENT_REG_DATE then S.t9_code												else T.t9_code end				
				,T.InsurerCode											= case when  S.reg_Date = @CURRENT_REG_DATE then S.InsurerCode											else T.InsurerCode end				

				--,T.RPT_OFC_NM											= case when  S.reg_Date = @CURRENT_REG_DATE then S.RPT_OFF_NAME											else T.RPT_OFC_NM end				


			
				--,T.[MBU]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[MBU]												else T.[MBU] end				
				--,T.[L01]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L01]												else T.[L01] end				
				--,T.[L02]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L02]												else T.[L02] end				
				--,T.[L03]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L03]												else T.[L03] end				
				--,T.[L06]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L06]												else T.[L06] end				
				--,T.[L10]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L10]												else T.[L10] end				
				--,T.[GD1]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[GD1]												else T.[GD1] end				
				--,T.[RPTCURR1_CD]										= case when  S.reg_Date = @CURRENT_REG_DATE then S.[RPTCURR1_CD]										else T.[RPTCURR1_CD] end				
				--,T.[RPTCURR2_CD]										= case when  S.reg_Date = @CURRENT_REG_DATE then S.[RPTCURR2_CD]										else T.[RPTCURR2_CD] end								
				--,T.RPTCURR1												= case when  S.reg_Date = @CURRENT_REG_DATE then S.RPTCURR1												else T.RPTCURR1 end				
				--,T.RPTCURR2												= case when  S.reg_Date = @CURRENT_REG_DATE then S.RPTCURR2												else T.RPTCURR2 end							

				,T.RPT_OFC_NM											=   S.RPT_OFF_NAME				
				,T.[MBU]												=   S.[MBU]															
				,T.[L01]												=   S.[L01]													
				,T.[L02]												=   S.[L02]							
				,T.[L03]												=   S.[L03]										
				,T.[L06]												=   S.[L06]												
				,T.[L10]												=   S.[L10]											
				,T.[GD1]												=   S.[GD1]												
				,T.[RPTCURR1_CD]										=   S.[RPTCURR1_CD]											
				,T.[RPTCURR2_CD]										=   S.[RPTCURR2_CD]																
				,T.RPTCURR1												=   S.RPTCURR1									
				,T.RPTCURR2												=   S.RPTCURR2											


				--,T.solvency_II_regulatory_key							= case when  S.reg_Date = @CURRENT_REG_DATE then S.solvency_II_regulatory_key							else T.solvency_II_regulatory_key end				
				,T.solvency_II_regulatory_key							= S.solvency_II_regulatory_key
				,T.[CLMS_PROCSS_CLM_DEPT]								= case when  S.reg_Date = @CURRENT_REG_DATE then S.[CLMS_PROCSS_CLM_DEPT]								else T.[CLMS_PROCSS_CLM_DEPT] end						
			--	,T.[TIRS_UW_ASSM_CEDED_NAME]							= case when  S.reg_Date = @CURRENT_REG_DATE then S.[TIRS_UW_ASSM_CEDED_NAME]							else T.[TIRS_UW_ASSM_CEDED_NAME] end
				,T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES]					= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES]					else T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES] end	
				,T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD]				else T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD]	end	
				,T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate]				else T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate]	end	
				,T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD]			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD]			else T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD]end	
				,T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium]			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium]			else T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium]	end	
				,T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD]		= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD]		else T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD]	end	
				,T.[SUMMABLE_UEPR] 										= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_UEPR]										else T.[SUMMABLE_UEPR]				end	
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

					+ CASE WHEN isnull(T.RPT_OFC_NM,'')											<> isnull(S.RPT_OFF_NAME,'')				THEN CHAR(13)+CHAR(10)+'RPT_OFC_NM:' + isnull(T.RPT_OFC_NM,'') + ' -> '  +  isnull(S.RPT_OFF_NAME,'')  ELSE '' END   


					+ CASE WHEN isnull(T.[MBU],'')												<> isnull(S.[MBU],'')						THEN CHAR(13)+CHAR(10)+'MBU:' + isnull(T.[MBU],'') + ' -> '  +  isnull(S.[MBU],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L01],'')												<> isnull(S.[L01],'')						THEN CHAR(13)+CHAR(10)+'L01:' + isnull(T.[L01],'') + ' -> '  +  isnull(S.[L01],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L02],'')												<> isnull(S.[L02],'')						THEN CHAR(13)+CHAR(10)+'L02:' + isnull(T.[L02],'') + ' -> '  +  isnull(S.[L02],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L03],'')												<> isnull(S.[L03],'')						THEN CHAR(13)+CHAR(10)+'L03:' + isnull(T.[L03],'') + ' -> '  +  isnull(S.[L03],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L06],'')												<> isnull(S.[L06],'')						THEN CHAR(13)+CHAR(10)+'L06:' + isnull(T.[L06],'') + ' -> '  +  isnull(S.[L06],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L10],'')												<> isnull(S.[L10],'')						THEN CHAR(13)+CHAR(10)+'L10:' + isnull(T.[L10],'') + ' -> '  +  isnull(S.[L10],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[GD1],'')												<> isnull(S.[GD1],'')						THEN CHAR(13)+CHAR(10)+'GD1:' + isnull(T.[GD1],'') + ' -> '  +  isnull(S.[GD1],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[RPTCURR1_CD],'')										<> isnull(S.[RPTCURR1_CD],'')				THEN CHAR(13)+CHAR(10)+'RPTCURR1_CD:' + isnull(T.[RPTCURR1_CD],'') + ' -> '  +  isnull(S.[RPTCURR1_CD],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[RPTCURR2_CD],'')										<> isnull(S.[RPTCURR2_CD],'')				THEN CHAR(13)+CHAR(10)+'RPTCURR2_CD:' + isnull(T.[RPTCURR2_CD],'') + ' -> '  +  isnull(S.[RPTCURR2_CD],'')  ELSE '' END   
			

					+ CASE WHEN isnull(CAST(T.RPTCURR1  AS numeric(9,6)),0)						<> isnull(CAST(S.RPTCURR1  AS numeric(9,6)),0)	THEN CHAR(13)+CHAR(10)+'RPTCURR1:'  + convert(varchar, isnull(T.RPTCURR1,0), 1) +  ' -> '   +  convert(varchar, isnull(S.RPTCURR1,0), 1) ELSE '' END   
					+ CASE WHEN isnull(CAST(T.RPTCURR2  AS numeric(9,6)),0)						<> isnull(CAST(S.RPTCURR2  AS numeric(9,6)),0)	THEN CHAR(13)+CHAR(10)+'RPTCURR2:'  + convert(varchar, isnull(T.RPTCURR2,0), 1) +  ' -> '   +  convert(varchar, isnull(S.RPTCURR2,0), 1) ELSE '' END   
	
					
					+ CASE WHEN isnull(T.solvency_II_regulatory_key,0)							<> isnull(S.solvency_II_regulatory_key,0)	THEN CHAR(13)+CHAR(10)+'solvency_II_regulatory_key:' + isnull(cast(T.solvency_II_regulatory_key as varchar),'') + ' -> '  +  isnull(cast(S.solvency_II_regulatory_key as varchar),'')  ELSE '' END  
				
					+ CASE WHEN isnull(T.[CLMS_PROCSS_CLM_DEPT],'')								<> isnull(S.[CLMS_PROCSS_CLM_DEPT] ,'')		THEN CHAR(13)+CHAR(10)+'CLMS_PROCSS_CLM_DEPT:' + isnull(T.CLMS_PROCSS_CLM_DEPT,'') + ' -> '  +  isnull(S.CLMS_PROCSS_CLM_DEPT,'')  ELSE '' END   
			--		+ CASE WHEN isnull(T.[TIRS_UW_ASSM_CEDED_NAME],'')							<> isnull(S.[TIRS_UW_ASSM_CEDED_NAME],'')	THEN CHAR(13)+CHAR(10)+'TIRS_UW_ASSM_CEDED_NAME:' + isnull(T.[TIRS_UW_ASSM_CEDED_NAME],'') + ' -> '  +  isnull(S.[TIRS_UW_ASSM_CEDED_NAME],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0)					<> isnull(S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0)				THEN CHAR(13)+CHAR(10)+'SUMMABLE_WRTN_PREM_ALL_DOC_TYPES:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0)				<> isnull(S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate],0)				<> isnull(S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_WRTN_PREM_No_Claims_Rebate:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD],0)			<> isnull(S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium],0)			<> isnull(S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_WRTN_PREM_Reinstatement_Premium:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium],0), 1) ELSE '' END   	
					+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD],0)		<> isnull(S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD],0), 1) ELSE '' END  
					+ CASE WHEN isnull(T.[SUMMABLE_UEPR],0)										<> isnull(S.[SUMMABLE_UEPR],0)									THEN CHAR(13)+CHAR(10)+'SUMMABLE_UEPR:' + convert(varchar, isnull(T.[SUMMABLE_UEPR],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_UEPR],0), 1) ELSE '' END   
				
					+ CASE WHEN isnull(T.[SUMMABLE_DAC],0)										<> isnull(S.[SUMMABLE_DAC],0)									THEN CHAR(13)+CHAR(10)+'SUMMABLE_DAC:' + convert(varchar, isnull(T.[SUMMABLE_DAC],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_DAC],0), 1) ELSE '' END   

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

				
		when NOT MATCHED BY SOURCE
		THEN 	UPDATE  SET T.[MATCH_SOURCE_FLAG]	=0,
							T.[Unmatched_Fields]	= 'Row no longer exists in source'	
		WHEN NOT MATCHED BY TARGET 
		THEN INSERT  ([TREATY_NBR] ,[UNDERWRITING_YEAR]  ,[CONTRACT_NBR]  ,ceded_ContracT_NBR    ,[TIRS_ORIG_CURR_CD]   ,  [TIRS_ORIG_CURR_NAME] ,		[lob_name]      ,  [reg_date] ,   [Financial_lOB],  [T7_code],  [T8_code],   [T9_code],  [InsurerCode],   [aslob] ,  [CLMS_PROCSS_CLM_DEPT] ,  [TIRS_UW_ASSM_CEDED_NAME] ,  [SUMMABLE_WRTN_PREM_ALL_DOC_TYPES]     ,[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD] ,[SUMMABLE_WRTN_PREM_No_Claims_Rebate] ,  [SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD] ,  [SUMMABLE_WRTN_PREM_Reinstatement_Premium] ,  [SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD] ,  [SUMMABLE_UEPR] , [SUMMABLE_DAC] ,  [SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES] ,  [SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD] ,  [SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate] ,  [SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD] ,  [SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium] ,  [SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD] ,  [SUMMABLE_CEDED_UEPR] ,  [SUMMABLE_CEDED_DAC] ,  [Blended_Rate], SUMMABLE_UEPR_USD   ,   SUMMABLE_CEDED_UEPR_USD,   SUMMABLE_DAC_USD,   SUMMABLE_CEDED_DAC_USD,	   [SUMMABLE_Brokerage],  [SUMMABLE_Brokerage_USD],  [SUMMABLE_Commission],  [SUMMABLE_Commission_USD],  [SUMMABLE_tax_nonrefund],  [SUMMABLE_tax_nonrefund_USD],  [SUMMABLE_tax_on_prem],  [SUMMABLE_tax_on_prem_USD],  [SUMMABLE_Tax_refund],  [SUMMABLE_Tax_refund_USD],		SUMMABLE_CEDED_Brokerage ,  SUMMABLE_CEDED_Brokerage_USD ,  SUMMABLE_CEDED_Commission ,  SUMMABLE_CEDED_Commission_USD ,  SUMMABLE_CEDED_tax_nonrefund ,  SUMMABLE_CEDED_tax_nonrefund_USD ,  SUMMABLE_CEDED_tax_on_prem ,  SUMMABLE_CEDED_tax_on_prem_USD ,  SUMMABLE_CEDED_Tax_refund ,  SUMMABLE_CEDED_Tax_refund_USD ,	  RPT_OFC_NM,    [MBU],  [L01],  [L02],   [L03],   [L06],   [L10], [GD1]    ,[RPTCURR1_CD],      [RPTCURR2_CD],   RPTCURR1 ,  RPTCURR2, [SOURCE],MATCH_SOURCE_FLAG,AdjustmentType,[unmatched_fields],solvency_II_regulatory_key,Summable_Profit_Commission_Paid ,Summable_Profit_Commission_Paid_USD ,Summable_CEDED_Profit_Commission_Paid ,Summable_CEDED_Profit_Commission_Paid_USD ,Summable_Sliding_Scale_Commission ,Summable_Sliding_Scale_Commission_USD ,Summable_CEDED_Sliding_Scale_Commission ,Summable_CEDED_Sliding_Scale_Commission_USD ,Summable_Overrider_Commission	 ,Summable_Overrider_Commission_USD ,Summable_CEDED_Overrider_Commission ,Summable_CEDED_Overrider_Commission_USD ,Summable_Provisional_Commission ,Summable_Provisional_Commission_USD ,Summable_CEDED_Provisional_Commission ,Summable_CEDED_Provisional_Commission_USD ,Summable_Deferred_Commission ,Summable_Deferred_Commission_USD ,Summable_CEDED_Deferred_Commission ,Summable_CEDED_Deferred_Commission_USD, SUMMABLE_int_funds_gross,SUMMABLE_int_funds_gross_USD,SUMMABLE_CEDED_int_funds_gross,SUMMABLE_CEDED_int_funds_gross_USD,SUMMABLE_int_funds_wth,SUMMABLE_int_funds_wth_USD,SUMMABLE_CEDED_int_funds_wth,SUMMABLE_CEDED_int_funds_wth_USD, [SUMMABLE_fire_prevent_fund],[SUMMABLE_fire_prevent_fund_USD],[SUMMABLE_CEDED_fire_prevent_fund],[SUMMABLE_CEDED_fire_prevent_fund_USD],[SUMMABLE_xch_diff],[SUMMABLE_xch_diff_USD],[SUMMABLE_CEDED_xch_diff],[SUMMABLE_CEDED_xch_diff_USD]  )
		VALUES  (S.[TREATY_NBR] , S.[UNDERWRITING_YEAR] ,S.[CONTRACT_NBR] ,S.ceded_ContracT_NBR  ,S.[TIRS_ORIG_CURR_CD] ,S.[TIRS_ORIG_CURR_NAME] ,	  S.[lob_name]      ,S.[reg_date] , S.[Financial_lOB],S.[T7_Code],S.[T8_Code], S.[T9_code],S.[InsurerCode], S.[aslob] ,S.[CLMS_PROCSS_CLM_DEPT] ,S.[TIRS_UW_ASSM_CEDED_NAME] ,S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES] ,S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD] ,S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate] ,S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD] ,S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium] ,S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD] ,S.[SUMMABLE_UEPR],S.[SUMMABLE_DAC] ,S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES] ,S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD] ,S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate] ,S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD] ,S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium] ,S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD] ,S.[SUMMABLE_CEDED_UEPR] ,S.[SUMMABLE_CEDED_DAC] ,S.[Blended_Rate], S.SUMMABLE_UEPR_USD , S.SUMMABLE_CEDED_UEPR_USD, S.SUMMABLE_DAC_USD, S.SUMMABLE_CEDED_DAC_USD,  S.[SUMMABLE_Brokerage],S.[SUMMABLE_Brokerage_USD],S.[SUMMABLE_Commission],S.[SUMMABLE_Commission_USD],S.[SUMMABLE_tax_nonrefund],S.[SUMMABLE_tax_nonrefund_USD],S.[SUMMABLE_tax_on_prem],S.[SUMMABLE_tax_on_prem_USD],S.[SUMMABLE_Tax_refund],S.[SUMMABLE_Tax_refund_USD]  , S.SUMMABLE_CEDED_Brokerage ,S.SUMMABLE_CEDED_Brokerage_USD ,S.SUMMABLE_CEDED_Commission ,S.SUMMABLE_CEDED_Commission_USD ,S.SUMMABLE_CEDED_tax_nonrefund ,S.SUMMABLE_CEDED_tax_nonrefund_USD ,S.SUMMABLE_CEDED_tax_on_prem ,S.SUMMABLE_CEDED_tax_on_prem_USD ,S.SUMMABLE_CEDED_Tax_refund ,S.SUMMABLE_CEDED_Tax_refund_USD ,	S.RPT_OFF_NAME, S.[MBU],S.[L01],S.[L02], S.[L03], S.[L06], S.[L10], S.[GD1]  ,S.[RPTCURR1_CD],  S.[RPTCURR2_CD], S.RPTCURR1 ,S.RPTCURR2, [Source],
		case when  S.reg_Date =  @CURRENT_REG_DATE then 1 else 0 end		
		,AdjustmentType,case when  S.reg_Date =  @CURRENT_REG_DATE then '' else 'Row was added for Reg Date that is not current: '+ CONVERT(VARCHAR(10), @CURRENT_REG_DATE, 111) end
		,solvency_II_regulatory_key ,S.Summable_Profit_Commission_Paid ,S.Summable_Profit_Commission_Paid_USD ,S.Summable_CEDED_Profit_Commission_Paid ,S.Summable_CEDED_Profit_Commission_Paid_USD ,S.Summable_Sliding_Scale_Commission ,S.Summable_Sliding_Scale_Commission_USD ,S.Summable_CEDED_Sliding_Scale_Commission ,S.Summable_CEDED_Sliding_Scale_Commission_USD ,S.Summable_Overrider_Commission	 ,S.Summable_Overrider_Commission_USD ,S.Summable_CEDED_Overrider_Commission ,S.Summable_CEDED_Overrider_Commission_USD ,S.Summable_Provisional_Commission ,S.Summable_Provisional_Commission_USD ,S.Summable_CEDED_Provisional_Commission ,S.Summable_CEDED_Provisional_Commission_USD ,S.Summable_Deferred_Commission ,S.Summable_Deferred_Commission_USD ,S.Summable_CEDED_Deferred_Commission ,S.Summable_CEDED_Deferred_Commission_USD, S.SUMMABLE_int_funds_gross,S.SUMMABLE_int_funds_gross_USD,S.SUMMABLE_CEDED_int_funds_gross,S.SUMMABLE_CEDED_int_funds_gross_USD,S.SUMMABLE_int_funds_wth,S.SUMMABLE_int_funds_wth_USD,S.SUMMABLE_CEDED_int_funds_wth,S.SUMMABLE_CEDED_int_funds_wth_USD,S.[SUMMABLE_fire_prevent_fund],S.[SUMMABLE_fire_prevent_fund_USD],S.[SUMMABLE_CEDED_fire_prevent_fund],S.[SUMMABLE_CEDED_fire_prevent_fund_USD],S.[SUMMABLE_xch_diff],S.[SUMMABLE_xch_diff_USD],S.[SUMMABLE_CEDED_xch_diff],S.[SUMMABLE_CEDED_xch_diff_USD]
		);



		DROP TABLE #base_key
		DROP TABLE #UEPR_PREP
		DROP TABLE #UEPR_PREP2
		DROP TABLE #UEPR_PREP3
		DROP TABLE #SUM_DR	
		DROP TABLE #underwriting_load
		DROP TABLE #A2
		DROP TABLE #accounting_periods
		

END