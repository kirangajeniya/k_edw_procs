-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_populate_RS_TIRS_CLAIMS_SUN4



CREATE PROCEDURE dbo.usp_populate_RS_TIRS_CLAIMS_SUN4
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
				RTRIM(LTRIM(cast (ad.und_yr as varchar(4))))							COLLATE Latin1_General_CI_AI	as AccidentYear, 
				cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime)					as reg_date,
				RTRIM(LTRIM( AM.ASLOB))													COLLATE Latin1_General_CI_AI	AS ASLOB,
				--RTRIM(LTRIM(tm.clm_rpt_flg))											COLLATE Latin1_General_CI_AI	as CLMS_PROCSS_CLM_DEPT,
				--CASE tm.assumed_ceded_flg when 'C' then 'Ceded' when 'A' then 'Assumed' end COLLATE Latin1_General_CI_AI  as TIRS_UW_ASSM_CEDED_NAME,
				ad.assumed_ceded_flg													COLLATE Latin1_General_CI_AI	as assumed_ceded_flg,
				solvency_II_regulatory_key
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
				where ad.status_flg  = 'P'
			)	
			


		SELECT   cte.TREATY_NBR, cte.UNDERWRITING_YEAR , cte.CONTRACT_NBR,  cte.CEDED_CONTRACT_NBR  , cte.TIRS_ORIG_CURR_CD, cte.TIRS_ORIG_CURR_NAME ,solvency_II_regulatory_key,
		cte.lob_name,AccidentYear, aslob, /*CLMS_PROCSS_CLM_DEPT,*/assumed_ceded_flg,reg_date --MissingSeqID as reg_date  
		into #base_key
		FROM CTE
		-- OPTION (MAXRECURSION 0) ;

		 


		SELECT * into #OS_LOSS_Prep FROM (
			SELECT 
			RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI	as CONTRACT_NBR,
			RTRIM(LTRIM(ad.curr_cd))												COLLATE Latin1_General_CI_AI	as TIRS_ORIG_CURR_CD,
			RTRIM(LTRIM(lob.desc_txt))												COLLATE Latin1_General_CI_AI	as LOB_NAME,
			RTRIM(LTRIM(cast (ad.und_yr as varchar(4))))							COLLATE Latin1_General_CI_AI    as AccidentYear, 
			cast (acct_to_dt as datetime)																			as acct_to_dt,
			cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime)					as reg_date, 
			isnull(ab.os_losses,0)																					as OS_LOSS,
			isnull(ab.os_lae,0)																						as os_loss_exp,
			ad.assumed_ceded_flg													COLLATE Latin1_General_CI_AI	as assumed_ceded_flg
			FROM  				
				src_tirs_db.dbo.acct_byline ab
				inner join SRC_TIRS_DB.dbo.acct_doc ad on ab.doc_key = ad.doc_key
				left outer join SRC_TIRS_DB.dbo.xrf_doc_type DC on AD.doc_type_cd=DC.doc_type_cd
				left outer join SRC_TIRS_DB.dbo.trty_master tm on tm.trty_key = ad.trty_key
				LEFT outer join SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = ab.pr_cls_cd
				where 	 RTRIM(LTRIM(DC.desc_txt))  in  (
				'Portfolio'
				,'Reported' 
				,'Accrual'
				,'Correction'
				,'Deposit'
				,'Cancellation'
				) and  ad.status_flg  = 'P'
		 )
			a

		CREATE clustered INDEX PIndex
		ON #OS_LOSS_Prep (CONTRACT_NBR, TIRS_ORIG_CURR_CD,LOB_NAME,AccidentYear,acct_to_dt,reg_date)


		--For each row, SUM all OS_LOSS for the accounting to date 
		;with OS_Loss_Prep2 as(
			SELECT  P1.CONTRACT_NBR, P1.assumed_ceded_flg ,P1.reg_date,P1.TIRS_ORIG_CURR_CD,p1.LOB_NAME,P1.AccidentYear, P1.acct_to_dt  as max_acct_to_dt,
			 p2.os_loss2 as os_loss,	os_loss_exp2 as os_loss_exp
			 FROM #OS_LOSS_Prep P1 
			 outer apply (
				 SELECT SUM(p2.os_loss)  as  os_loss2 , SUM(p2.os_loss_exp) as os_loss_exp2 
				 FROM #OS_LOSS_Prep P2 
				 where  P1.CONTRACT_NBR=p2.CONTRACT_NBR
				 and P1.assumed_ceded_flg= p2.assumed_ceded_flg
				 and p1.TIRS_ORIG_CURR_CD=p2.TIRS_ORIG_CURR_CD
				 and p1.LOB_NAME=p2.LOB_NAME
				 and p1.acct_to_dt=p2.acct_to_dt
				 and p1.AccidentYear=p2.AccidentYear
				 and p1.reg_date >= P2.reg_date
				
			)p2
		)

		, OS_LOSS_PREP3 as(
			SELECT CONTRACT_NBR, assumed_ceded_flg, TIRS_ORIG_CURR_CD,LOB_NAME,AccidentYear, reg_Date
			, case when row = 1 then os_loss else 0 end as os_Loss,
			  case when row = 1 then os_loss_exp else 0 end as os_Loss_EXP,
			 ROW_NUMBER() OVER(PARTITION BY P.CONTRACT_NBR, P.assumed_ceded_flg, P.TIRS_ORIG_CURR_CD,P.lob_name,P.AccidentYear ORDER BY P.reg_date) AS Row2 -- order by reg_date, the next CTE will pull determine the difference between the current OS Loss and the prior month OS_Loss	
			 FROM (
					SELECT CONTRACT_NBR, assumed_ceded_flg, TIRS_ORIG_CURR_CD, LOB_NAME,AccidentYear,reg_date, O.os_loss, O.os_loss_exp, O.max_acct_to_dt
					,RANK() OVER (PARTITION by B.contract_NBR, B.assumed_ceded_flg, B.TIRS_ORIG_CURR_CD,AccidentYear, /*B.lob_NAME , */ B.reg_date order by O.max_acct_to_dt  desc  )  as row -- only take the max acct to date for the  contract and currency code
					FROM #base_key B
					outer apply 
					(
						SELECT top 1 os_loss, os_loss_exp,  max_acct_to_dt
						  FROM OS_Loss_Prep2 O 
						where o.CONTRACT_NBR=B.CONTRACT_NBR
						and o.assumed_ceded_flg=B.assumed_ceded_flg
						and O.TIRS_ORIG_CURR_CD=B.TIRS_ORIG_CURR_CD
						and O.LOB_NAME=B.LOB_NAME
						and O.AccidentYear=B.AccidentYear
						and B.reg_date >= O.reg_date
						order by O.max_acct_to_dt desc
					) O
			) P
		)


		--,OS_LOSS as  (
		SELECT  
		 P1.CONTRACT_NBR,P1.assumed_ceded_flg, P1.reg_date , P1.TIRS_ORIG_CURR_CD,p1.LOB_NAME,p1.AccidentYear,
		 P1.os_loss,
		 P1.os_loss_exp,
		 P1.os_loss -isnull(O.os_loss,0)  as SUMMABLE_OS_LOSS,
		 P1.os_loss_exp -isnull(O.os_loss_exp,0)  as SUMMABLE_OS_LOSS_EXP
		into #OS_LOSS
		FROM OS_LOSS_PREP3 as P1
		 left join OS_LOSS_PREP3 as O on P1.Row2-1=O.Row2
		 and P1.CONTRACT_NBR=O.CONTRACT_NBR
		 and P1.assumed_ceded_flg=O.assumed_ceded_flg
		 and P1.TIRS_ORIG_CURR_CD=O.TIRS_ORIG_CURR_CD
		 and P1.LOB_NAME=O.LOB_NAME 
		 and p1.AccidentYear=O.AccidentYear
		 --)


		CREATE clustered INDEX PIndex
		ON #OS_LOSS (CONTRACT_NBR, TIRS_ORIG_CURR_CD,LOB_NAME,AccidentYear, reg_date)


		SELECT P2.accounting_period_date as reg_date, isnull(P1.accounting_period_close_date+1,'') Accounting_Start_Date, P2.accounting_period_close_date as Accounting_End_Date 
		into #accounting_periods FROM Insight.dbo.accounting_periods P2 left join
		Insight.dbo.accounting_periods P1 on P2.accounting_period_key =P1.accounting_period_key+1;


		;with ACCOUNTING_LOSS_PAID as (
 			SELECT  
			RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI	as CONTRACT_NBR,
			AD.assumed_ceded_flg													COLLATE Latin1_General_CI_AI	as assumed_ceded_flg,
			RTRIM(LTRIM(ad.curr_cd))												COLLATE Latin1_General_CI_AI	as TIRS_ORIG_CURR_CD,
			RTRIM(LTRIM(lob.desc_txt))												COLLATE Latin1_General_CI_AI	as LOB_NAME,
			RTRIM(LTRIM(cast (ad.und_yr as varchar(4))))							COLLATE Latin1_General_CI_AI	as AccidentYear,
			cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime)					as reg_date, 	 
			SUM(isnull(ab.loss_pd,0))																				as Summable_LOSS_PAID,
			SUM (isnull(ab.loss_pd* xt.xch_rt,0) )																	as SUMMABLE_LOSS_PAID_USD, 
			SUM(isnull(ab.xpns_amt,0))																				as SUMMABLE_LOSS_EXP_PAID, 
			SUM(isnull(ab.xpns_amt * xt.xch_rt,0))																	as SUMMABLE_LOSS_EXP_PAID_USD,
			SUM(isnull(LAE,0))																						as SUMMABLE_LAE,
			SUM(isnull(LAE * xt.xch_rt,0))																			as SUMMABLE_LAE_USD,
			SUM(isnull(CASH_LOSS_ADV_AMT,0))																		as SUMMABLE_CASH_LOSS_ADV_AMT,
			SUM(isnull(CASH_LOSS_ADV_AMT  * xt.xch_rt,0))															as SUMMABLE_CASH_LOSS_ADV_AMT_USD,
			SUM(isnull(CASH_LOSS_REFUND,0))																			as SUMMABLE_CASH_LOSS_REFUND,
			SUM(isnull(CASH_LOSS_REFUND  * xt.xch_rt,0))															as SUMMABLE_CASH_LOSS_REFUND_USD,
			SUM(isnull(no_clm_rebate,0)	)																			as SUMMABLE_NO_CLM_RBT,
			SUM(isnull(no_clm_rebate * xt.xch_rt,0))																as SUMMABLE_NO_CLM_RBT_USD
			FROM  				
			src_tirs_db.dbo.acct_byline ab
			inner join SRC_TIRS_DB.dbo.acct_doc ad on ab.doc_key = ad.doc_key
			left outer join SRC_TIRS_DB.dbo.xrf_doc_type DC on AD.doc_type_cd=DC.doc_type_cd
			LEFT outer join SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = ab.pr_cls_cd
			LEFT outer join SRC_TIRS_DB.dbo.xrf_curr_cds AS xt ON ad.curr_cd = xt.curr_cd AND cast(isnull(ad.reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime) = xt.xch_rt_dt
			where ad.status_flg  = 'P'
			group by 
			RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4)))),
			AD.assumed_ceded_flg,
			RTRIM(LTRIM(ad.curr_cd)),
			RTRIM(LTRIM(lob.desc_txt)),
			RTRIM(LTRIM(cast (ad.und_yr as varchar(4)))),
			cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime)
		)


		,CLM_LOSS_PAID_OSLR as (
			SELECT 
			RTRIM(LTRIM(cast(tm.trty_no as varchar(5))))				COLLATE Latin1_General_CI_AI						as TREATY_NBR,
			RTRIM(LTRIM(cast (tm.und_yr as varchar(4))))				COLLATE Latin1_General_CI_AI						as UNDERWRITING_YEAR,
			RTRIM(LTRIM(CAST (tm.trty_no as char(5)) 
			+ cast (tm.und_yr as char(4))))								COLLATE Latin1_General_CI_AI						as CONTRACT_NBR,
			RTRIM(LTRIM(CAST (ceded_tm.trty_no as char(5)) + cast (ceded_tm.und_yr as char(4))))COLLATE Latin1_General_CI_AI	as CEDED_CONTRACT_NBR, 
			ISNULL(RTRIM(LTRIM(ct.curr_cd)),RTRIM(LTRIM(claim.curr_cd)))COLLATE Latin1_General_CI_AI						as TIRS_ORIG_CURR_CD,
			RTRIM(LTRIM(cn.curr_nm))									COLLATE Latin1_General_CI_AI						as TIRS_ORIG_CURR_NAME,
			RTRIM(LTRIM(lob.desc_txt))									COLLATE Latin1_General_CI_AI						as TIRS_LOB_NAME,
			cast (YEAR(	cast(claim.loss_dt as datetime)) as varchar(4))														AS AccidentYear,
			cast(claim.loss_dt as datetime)																					AS ClaimLossDate,			 
			cast(isnull(ct.reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, claim.create_dt), 0)) as datetime)					 	as REG_DATE,
			RTRIM(LTRIM(AM.ASLOB))										COLLATE Latin1_General_CI_AI						AS ASLOB,
		--	RTRIM(LTRIM(tm.clm_rpt_flg))								COLLATE Latin1_General_CI_AI						as CLMS_PROCSS_CLM_DEPT,
			TM.assumed_ceded_flg										COLLATE Latin1_General_CI_AI						as assumed_ceded_flg,
			--CASE tm.assumed_ceded_flg 
			--	when 'C' then 'Ceded' when 'A'
			--	then 'Assumed'
			--end															COLLATE Latin1_General_CI_AI						as TIRS_UW_ASSM_CEDED_NAME,
			cast(isnull(CAT.cat_key,-9999) as varchar(20))				COLLATE Latin1_General_CI_AI						AS CAT_KEY,
			cast (isnull(CatCode.SunCatCode,'') as varchar(10))			COLLATE Latin1_General_CI_AI						as CatCode, 
			cast (isnull(ct.trans_key,'') as varchar(10))				COLLATE Latin1_General_CI_AI						as TIRS_CLM_CD, 
			cast (isnull(claim.clm_key,'') as varchar(10))				COLLATE Latin1_General_CI_AI						as Claim_NBR, 
			ISNULL(ct.trc_xpns,0)  + ISNULL(ct.indmnty_amt,0)																as Summable_LOSS_PAID,
			ISNULL(ct.xpns_amt,0)																							as SUMMABLE_LAE, 
			(ISNULL(ct.trc_xpns,0)  + ISNULL(ct.indmnty_amt,0)) * isnull(xt.xch_rt ,0)										as SUMMABLE_LOSS_PAID_USD,
			ISNULL(ct.xpns_amt   *   xt.xch_rt 	,0)																			as SUMMABLE_LAE_USD,
			ISNULL(ct.delta_ac_rsrvs,0)				  + ISNULL(ct.delta_rsrvs,0)											as Summable_OS_LOSS , 
			ISNULL(ct.delta_lae_rsrvs,0)																					as Summable_os_loss_exp, 
			ISNULL(ct.delta_ac_rsrvs* xt.xch_rt ,0)	  + ISNULL(ct.delta_rsrvs * xt.xch_rt ,0)								as Summable_OS_LOSS_USD , 
			ISNULL(ct.delta_lae_rsrvs* xt.xch_rt ,0)																		as Summable_os_loss_exp_USD,
			solII.solvency_II_regulatory_key
			FROM src_tirs_db.dbo.claim
			inner JOIN src_tirs_db.dbo.claim_trans ct ON ct.clm_key = claim.clm_key
			LEFT OUTER JOIN src_tirs_db.dbo.trty_master tm on tm.trty_key = claim.trty_key
			left outer join SRC_TIRS_DB.dbo.trty_master ceded_tm on ceded_tm.trty_key = CT.Ceded_trty_key
			LEFT OUTER JOIN src_tirs_db.dbo.xrf_claim_type_cds cc ON claim.claim_type_cd = cc.claim_type_cd 
			LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = claim.lob_key 
			LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_annl_stmt_line aslob on lob.annl_stmt_key = aslob.annl_stmt_key
			LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_curr_names cn ON ct.curr_cd = cn.curr_cd  
			LEFT OUTER JOIN SRC_TIRS_DB.dbo.claim_cat CAT on CAT.clm_key=claim.clm_key
			LEFT OUTER JOIN IBNR.dbo.CatCode_Mapping CatCode ON cast(isnull(CAT.cat_key,-9999) as varchar(20))	 = CatCode.EDWCatCode collate DATABASE_DEFAULT
            AND CatCode.PolicySource='TIRS'
			LEFT outer join SRC_TIRS_DB.dbo.xrf_curr_cds AS xt ON ct.curr_cd = xt.curr_cd AND 
			cast(isnull(ct.reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, claim.create_dt), 0)) as datetime) = xt.xch_rt_dt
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
			where RTRIM(LTRIM(cc.desc_txt))	 not in ('Informational Only', 'Sub Claim')  

		)


		,CLM_LOAD AS (
		SELECT *-- into Sandbox.dbo.RS_TIRS_CLAIMS 
		FROM (
		select  BK.TREATY_NBR, BK.UNDERWRITING_YEAR ,BK.Ceded_CONTRACT_NBR, cast(BK.CONTRACT_NBR as varchar (25)) as CONTRACT_NBR, BK.TIRS_ORIG_CURR_CD, BK.TIRS_ORIG_CURR_NAME ,
		BK.lob_name, BK.AccidentYear,  BK.aslob,  --Bk.CLMS_PROCSS_CLM_DEPT, 
		CASE Bk.assumed_ceded_flg when 'C' then 'Ceded' when 'A' then 'Assumed' end  as TIRS_UW_ASSM_CEDED_NAME,
		
		Bk.reg_date ,'n/a' as Claim_NBR, CAST(TREATY_NBR AS VARCHAR(255)) as  TIRS_CLM_CD,'' as CatCode, '-9999' as CAT_KEY,solvency_II_regulatory_key,
		NULL AS CLAIMLOSSDATE,
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.Summable_LOSS_PAID END,0) as Money) AS Summable_LOSS_PAID ,
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.SUMMABLE_LOSS_PAID_USD  END,0)as Money)  AS SUMMABLE_LOSS_PAID_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.SUMMABLE_LOSS_EXP_PAID  END,0)as Money)  AS SUMMABLE_LOSS_EXP_PAID , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.SUMMABLE_LOSS_EXP_PAID_USD  END,0)as Money)  AS SUMMABLE_LOSS_EXP_PAID_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.SUMMABLE_LAE END,0)as Money)  AS SUMMABLE_LAE , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.SUMMABLE_LAE_USD END,0)as Money)  AS SUMMABLE_LAE_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.SUMMABLE_CASH_LOSS_ADV_AMT END,0)as Money)  AS SUMMABLE_CASH_LOSS_ADV_AMT , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.SUMMABLE_CASH_LOSS_ADV_AMT_USD END,0)as Money)  AS SUMMABLE_CASH_LOSS_ADV_AMT_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.SUMMABLE_CASH_LOSS_REFUND END,0)as Money)  AS SUMMABLE_CASH_LOSS_REFUND , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.SUMMABLE_CASH_LOSS_REFUND_USD END,0)as Money)  AS SUMMABLE_CASH_LOSS_REFUND_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.SUMMABLE_NO_CLM_RBT END,0)as Money)  AS SUMMABLE_NO_CLM_RBT , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.SUMMABLE_NO_CLM_RBT_USD END,0)as Money)  AS SUMMABLE_NO_CLM_RBT_USD , 


		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else  OS.SUMMABLE_OS_LOSS END,0)as Money)  AS SUMMABLE_OS_LOSS , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else  OS.SUMMABLE_OS_LOSS_EXP END,0)as Money)  AS SUMMABLE_OS_LOSS_EXP , 

		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else  OS.SUMMABLE_OS_LOSS * RA.EXCHANGE_RATE  END,0)as Money)  AS SUMMABLE_OS_LOSS_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else  OS.SUMMABLE_OS_LOSS_EXP * RA.EXCHANGE_RATE END,0)as Money)  AS SUMMABLE_OS_LOSS_EXP_USD,




		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.Summable_LOSS_PAID						else 0 END,0)as Money)  AS Summable_Ceded_LOSS_PAID ,
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.SUMMABLE_LOSS_PAID_USD					else 0 END,0)as Money)  AS SUMMABLE_Ceded_LOSS_PAID_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.SUMMABLE_LOSS_EXP_PAID					else 0 END,0)as Money)  AS SUMMABLE_Ceded_LOSS_EXP_PAID , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.SUMMABLE_LOSS_EXP_PAID_USD				else 0 END,0)as Money)  AS SUMMABLE_Ceded_LOSS_EXP_PAID_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.SUMMABLE_LAE								else 0 END,0)as Money)  AS SUMMABLE_Ceded_LAE , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.SUMMABLE_LAE_USD							else 0 END,0)as Money)  AS SUMMABLE_Ceded_LAE_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.SUMMABLE_CASH_LOSS_ADV_AMT				else 0 END,0)as Money)  AS SUMMABLE_Ceded_CASH_LOSS_ADV_AMT , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.SUMMABLE_CASH_LOSS_ADV_AMT_USD			else 0 END,0)as Money)  AS SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.SUMMABLE_CASH_LOSS_REFUND				else 0 END,0)as Money)  AS SUMMABLE_Ceded_CASH_LOSS_REFUND , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.SUMMABLE_CASH_LOSS_REFUND_USD			else 0 END,0)as Money)  AS SUMMABLE_Ceded_CASH_LOSS_REFUND_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.SUMMABLE_NO_CLM_RBT						else 0 END,0)as Money)  AS SUMMABLE_Ceded_NO_CLM_RBT , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.SUMMABLE_NO_CLM_RBT_USD					else 0 END,0)as Money)  AS SUMMABLE_Ceded_NO_CLM_RBT_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then OS.SUMMABLE_OS_LOSS							else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then OS.SUMMABLE_OS_LOSS_EXP						else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS_EXP , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then OS.SUMMABLE_OS_LOSS * RA.EXCHANGE_RATE		else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then OS.SUMMABLE_OS_LOSS_EXP * RA.EXCHANGE_RATE	else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS_EXP_USD 


		from #base_Key BK 
		LEFT JOIN ACCOUNTING_LOSS_PAID PC on BK.CONTRACT_NBR=PC.CONTRACT_NBR and BK.LOB_NAME=PC.LOB_NAME and ISNULL(BK.AccidentYear,'')=ISNULL(PC.AccidentYear,'') and BK.TIRS_ORIG_CURR_CD=PC.TIRS_ORIG_CURR_CD and BK.reg_date=PC.reg_date and BK.assumed_ceded_flg=PC.assumed_ceded_flg
		LEFT JOIN #OS_LOSS OS on BK.CONTRACT_NBR=OS.CONTRACT_NBR and BK.LOB_NAME=OS.LOB_NAME and ISNULL(BK.AccidentYear,'')=ISNULL(OS.AccidentYear,'') 
		AND BK.TIRS_ORIG_CURR_CD=OS.TIRS_ORIG_CURR_CD and BK.reg_date= OS.reg_date   and BK.assumed_ceded_flg=OS.assumed_ceded_flg
		left join EDW_PREPROD.dbo.EDW_TIRS_ROE RA on BK.TIRS_ORIG_CURR_CD=RA.TIRS_CURRENCY_CODE
		and BK.reg_date=RA.K1PERIOD_OF_TIME
		union all


		SELECT P.TREATY_NBR, P.underwriting_YEAR,P.CEDED_CONTRACT_NBR, P.CONTRACT_NBR, P.TIRS_ORIG_CURR_CD ,P.TIRS_ORIG_CURR_NAME,P.TIRS_LOB_NAME ,P.AccidentYear, P.aslob,--  P.CLMS_PROCSS_CLM_DEPT,
		CASE P.assumed_ceded_flg when 'C' then 'Ceded' when 'A' then 'Assumed' end  as TIRS_UW_ASSM_CEDED_NAME,
		 P.Reg_Date, P.Claim_NBR, P.TIRS_CLM_CD,P.CatCode, P.CAT_KEY,solvency_II_regulatory_key,
		 CLAIMLOSSDATE,
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else P.SUMMABLE_LOSS_PAID END,0) as Money) AS Summable_LOSS_PAID , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else P.SUMMABLE_LOSS_PAID_USD END,0) as Money) AS SUMMABLE_LOSS_PAID_USD , 
		CAST(0 as Money) ,
		CAST(0 as Money) ,
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else P.SUMMABLE_LAE END,0) as Money) AS SUMMABLE_LAE , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else P.SUMMABLE_LAE_USD END,0) as Money)  AS SUMMABLE_LAE_USD , 
		CAST(0 as Money) ,
		CAST(0 as Money),
		CAST(0 as Money),
		CAST(0 as Money),
		CAST(0 as Money),
		CAST(0 as Money),
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else SUMMABLE_OS_LOSS END,0)as Money)  AS SUMMABLE_OS_LOSS , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else SUMMABLE_OS_LOSS_EXP END,0)as Money)  AS SUMMABLE_OS_LOSS_EXP , 
		--CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else SUMMABLE_OS_LOSS * RA.EXCHANGE_RATE  END AS SUMMABLE_OS_LOSS_USD , 
		--CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else SUMMABLE_OS_LOSS_EXP * RA.EXCHANGE_RATE  END AS SUMMABLE_OS_LOSS_EXP_USD,

		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else SUMMABLE_OS_LOSS_USD			END,0)as Money)  AS SUMMABLE_OS_LOSS_USD , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else SUMMABLE_OS_LOSS_EXP_USD		END,0)as Money) AS SUMMABLE_OS_LOSS_EXP_USD,

		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then P.Summable_LOSS_PAID							else 0 END,0)as Money)  AS SUMMABLE_Ceded_LOSS_PAID , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then P.SUMMABLE_LOSS_PAID_USD						else 0  END,0)as Money)  AS SUMMABLE_Ceded_LOSS_PAID_USD , 
		CAST(0 as Money),
		CAST(0 as Money),
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then P.SUMMABLE_LAE									else 0 END,0)as Money)  AS SUMMABLE_Ceded_LAE , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then P.SUMMABLE_LAE_USD								else 0 END,0)as Money)  AS SUMMABLE_Ceded_LAE_USD , 
		CAST(0 as Money),
		CAST(0 as Money),
		CAST(0 as Money),
		CAST(0 as Money),
		CAST(0 as Money),
		CAST(0 as Money),
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then SUMMABLE_OS_LOSS								else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then SUMMABLE_OS_LOSS_EXP							else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS_EXP , 
		--CASE  P.assumed_ceded_flg  WHEN 'C' then SUMMABLE_OS_LOSS * RA.EXCHANGE_RATE				else 0 END AS SUMMABLE_Ceded_OS_LOSS_USD , 
		--CASE  P.assumed_ceded_flg  WHEN 'C' then SUMMABLE_OS_LOSS_EXP * RA.EXCHANGE_RATE			else 0 END AS SUMMABLE_Ceded_OS_LOSS_EXP_USD 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then SUMMABLE_OS_LOSS_USD							else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS_USD , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then SUMMABLE_OS_LOSS_EXP_USD						else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS_EXP_USD 
		 FROM CLM_LOSS_PAID_OSLR P
		) a
		)

		, TIRS_ACCONTING_PERIOD_T2_Code as
		(
			SELECT H.contract_NBR,H.RPT_OFF_NAME, TIM.[InsurerCode], H.lob_name, T2_code,H.T7_CODE,[T8_CODE],[T9_CODE],CLMS_PROCSS_CLM_DEPT, P.Reg_Date,[MBU],[L01],[L02],[L03],[L06],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD]  FROM  
			#accounting_periods P 
			inner join edw_preprod.dbo.T_Code_history H on P.Accounting_End_Date > H.START_DATE and P.Accounting_End_Date < H.end_date
			left join edw_staging..[TIRS_InsurerCodeMapping] TIM on H.RPT_OFF_NAME= TIM.[rpt_ofc_nm]
		)

		, L04_data AS (
		  SELECT H.TIRS_CLM_CD, H.CAT_KEY, H.CatCode,H.AccidentYear, H.L04, P.reg_date FROM #accounting_periods P
		  	inner join edw_preprod.dbo.TIRS_CATCODE_HISTORY H on P.Accounting_End_Date > H.START_DATE and P.Accounting_End_Date < H.end_date
		)
		
		SELECT

		C.TREATY_NBR,	C.UNDERWRITING_YEAR,	C.Ceded_CONTRACT_NBR,	C.CONTRACT_NBR,	C.TIRS_ORIG_CURR_CD, C.TIRS_ORIG_CURR_NAME, C.lob_name, ISNULL(L04_data.AccidentYear, C.AccidentYear) AS AccidentYear , C.aslob, C.TIRS_UW_ASSM_CEDED_NAME, C.reg_date, C.Claim_NBR	
		, C.TIRS_CLM_CD	,ISNULL(L04_data.CatCode,'') AS CatCode	,ISNULL(NULLIF(l04_data.CAT_KEY,''),'-9999') AS CAT_KEY , C.solvency_II_regulatory_key, C.CLAIMLOSSDATE, C.Summable_LOSS_PAID, C.SUMMABLE_LOSS_PAID_USD, C.SUMMABLE_LOSS_EXP_PAID , C.SUMMABLE_LOSS_EXP_PAID_USD
		, C.SUMMABLE_LAE, C.SUMMABLE_LAE_USD, C.SUMMABLE_CASH_LOSS_ADV_AMT, C.SUMMABLE_CASH_LOSS_ADV_AMT_USD, C.SUMMABLE_CASH_LOSS_REFUND, C.SUMMABLE_CASH_LOSS_REFUND_USD, C.SUMMABLE_NO_CLM_RBT
		, C.SUMMABLE_NO_CLM_RBT_USD	,C.SUMMABLE_OS_LOSS, C.SUMMABLE_OS_LOSS_EXP, C.SUMMABLE_OS_LOSS_USD, C.SUMMABLE_OS_LOSS_EXP_USD, C.Summable_Ceded_LOSS_PAID, C.SUMMABLE_Ceded_LOSS_PAID_USD
		, C.SUMMABLE_Ceded_LOSS_EXP_PAID, C.SUMMABLE_Ceded_LOSS_EXP_PAID_USD, C.SUMMABLE_Ceded_LAE, C.SUMMABLE_Ceded_LAE_USD, C.SUMMABLE_Ceded_CASH_LOSS_ADV_AMT, C.SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD
		, C.SUMMABLE_Ceded_CASH_LOSS_REFUND, C.SUMMABLE_Ceded_CASH_LOSS_REFUND_USD, C.SUMMABLE_Ceded_NO_CLM_RBT, C.SUMMABLE_Ceded_NO_CLM_RBT_USD, C.SUMMABLE_Ceded_OS_LOSS, C.SUMMABLE_Ceded_OS_LOSS_EXP 
		, C.SUMMABLE_Ceded_OS_LOSS_USD, C.SUMMABLE_Ceded_OS_LOSS_EXP_USD
		
		,cast ('TIRS'as varchar(20)) as [Source], cast('N/A' as varchar(20)) as AdjustmentType, H.t2_code as financial_lob,H.T7_CODE, H.T8_code,H.[T9_CODE],H.insurercode,CLMS_PROCSS_CLM_DEPT,RPT_OFF_NAME
		,[MBU],[L01],[L02],[L03], ISNULL(L04_data.L04,'') AS L04, [L06],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD]
		 , RPTCURR1 = CAST( iif (R.K1CURRENCY_CODE='USD',1, ROrig.RATE) * (1/NULLIF(RT1.RATE,0))  AS FLOAT)
		 , RPTCURR2=  CAST( IIF (R.K1CURRENCY_CODE='USD',1, ROrig.RATE) * (1/NULLIF(RT2.RATE,0))  AS FLOAT)
		   INTO #CLM_LOAD 
		from CLM_LOAD C
		left join TIRS_ACCONTING_PERIOD_T2_Code H 
		on	C.contract_nbr=H.contract_nbr 
		and C.reg_date =H.Reg_date
		and C.lob_name =H.lob_name
		LEFT JOIN L04_data ON L04_data.TIRS_CLM_CD=C.TIRS_CLM_CD AND l04_data.reg_date=C.reg_date AND C.TIRS_CLM_CD <> C.Treaty_NBR
		LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE R ON C.TIRS_ORIG_CURR_CD COLLATE DATABASE_DEFAULT =R.TIRS_CURRENCY_CODE COLLATE DATABASE_DEFAULT AND R.K1PERIOD_OF_TIME =C.reg_date
		OUTER APPLY (SELECT TOP 1 * FROM  SRC_SUN_DB.dbo.SSRFCNV Rorig WHERE Rorig.sun_DB='AWA' AND Rorig.CODE COLLATE DATABASE_DEFAULT=R.K1CURRENCY_CODE COLLATE DATABASE_DEFAULT AND Rorig.period= CAST( FORMAT( dateadd(month,-1, C.reg_date ), 'yyyy0MM', 'en-US' )  AS INT) ORDER BY Rorig.UPDATED DESC) AS Rorig
		OUTER APPLY (SELECT TOP 1 * FROM  SRC_SUN_DB.dbo.SSRFCNV RT1   WHERE RT1.sun_DB='AWA' AND RT1.CODE COLLATE DATABASE_DEFAULT=H.RPTCURR1_CD COLLATE DATABASE_DEFAULT AND RT1.period =CAST(FORMAT( dateadd(month,-1, C.reg_date ), 'yyyy0MM', 'en-US' ) AS INT) ORDER BY rt1.UPDATED DESC) AS Rt1
		OUTER APPLY (SELECT TOP 1 * FROM  SRC_SUN_DB.dbo.SSRFCNV RT2   WHERE RT2.sun_DB='AWA' AND RT2.CODE COLLATE DATABASE_DEFAULT=H.RPTCURR2_CD COLLATE DATABASE_DEFAULT AND RT2.period =CAST(FORMAT( dateadd(month,-1, C.reg_date ), 'yyyy0MM', 'en-US' ) AS INT) ORDER BY rt2.UPDATED DESC) AS Rt2
	
		--OUTER APPLY (SELECT TOP 1 * FROM  DM_DataStandard.dbo.L4Mapping DL4M WHERE  ISNULL(NULLIF(DL4M.accidentyear,'%'),ISNULL(YEAR(C.CLAIMLOSSDATE),'') ) = ISNULL(YEAR(C.CLAIMLOSSDATE),'')
		--																AND ISNULL(NULLIF(DL4M.cat_key,'%'),coalesce(C.CAT_KEY,'') ) = coalesce(C.CAT_KEY,'')
		--																AND ISNULL(NULLIF(DL4M.Source_System,'%'),'TIRS')= 'TIRS'  
		-- ORDER BY Priority_Key DESC  ) DL4M



		-- Add Openbox Assumed Data
		;with Mapping as (
		SELECT distinct 
		plcy_SRC,RPT_OFF_NAME, DIV_NAME,SUB_DEPT_CD,PRO_RATA_XOL_NAME,TRTY_FAC_NAME,DEPT_NAME, DEPT_CD,
		contract_NBR, Contract_Reference, actuariallob, sub_dept_name, financial_lob, SunBranchCode AS T7_Code, sif_OIF as T8_Code, t9_code, insurercode
		,INCEPT_DT
		FROM EDW_PREPROD.dbo.MAP_CONTRACT_EDW
		where plcy_SRC='OPENBOX'
		)
		INSERT INTO #CLM_LOAD
           ([TREATY_NBR]
           ,[UNDERWRITING_YEAR]
           ,[CONTRACT_NBR]
           ,[TIRS_ORIG_CURR_CD]
           ,[TIRS_ORIG_CURR_NAME]
           ,[lob_name]
           ,[AccidentYear]
           ,[aslob]
           ,[TIRS_UW_ASSM_CEDED_NAME]
           ,[reg_date]
		   ,[Claim_NBR]
           ,[TIRS_CLM_CD]
		   ,[CatCode]
           ,[CAT_KEY]
           --,[CLAIMLOSSDATE]
           ,[SUMMABLE_LOSS_PAID_USD]
           ,[SUMMABLE_LAE_USD]
           ,[SUMMABLE_OS_LOSS_USD]

		   ,[SUMMABLE_LOSS_PAID]
           ,[SUMMABLE_LAE]
           ,[SUMMABLE_OS_LOSS]

		   ,[Source]
		   ,[AdjustmentType]
		   ,financial_lob
		   ,t7_code
		   ,t8_code
		   ,t9_code
		   ,Insurercode
		   ,RPT_OFF_NAME
		   ,solvency_II_regulatory_key
		   ,[MBU],[L01],[L02],[L03],[L04], [L06],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD],[RPTCURR1] ,RPTCURR2
		
		   )	
		SELECT 'OB' as [TREATY_NBR],yoa as [UNDERWRITING_YEAR], M.contract_NBR,
		R.OrigCurrCode AS [TIRS_ORIG_CURR_CD]
		,R.OrigCurrCode AS TIRS_ORIG_CURR_NAME
		--,'UNITED STATES DOLLAR' as [TIRS_ORIG_CURR_NAME]
		,'N/A' as [lob_name]
		,isnull(year(dateofloss),yoa) as [AccidentYear] 
		,0 as [aslob]
		,'N/A' as [TIRS_UW_ASSM_CEDED_NAME]
		--,DATEADD(dd, -DAY(ClaimMovementDate) + 1, ClaimMovementDate) reg_date
		,accounting_Period_date as reg_date
		--,isnull(accounting_Period_date,DATEADD(dd, -DAY(ClaimMovementDate) + 1, ClaimMovementDate)) as reg_date
		,'N/A' as Claim_NBR
		,isnull(CONVERT(nvarchar(30), dateofloss, 101)	,yoa) + isnull(CATCODE,'') as TIRS_CLM_CD
		,'' as [CatCode]
		, CATCODE as [CAT_KEY]
		--, CAST(dateofloss AS DATETIME)  AS CLAIMLOSSDATE
		,CAST(SUM(CASE WHEN ClaimMovementTypeCode<>'ALA' then totalPaidUSD else 0 END) as money)  as [SUMMABLE_LOSS_PAID_USD] 
		--,CAST(SUM(CASE WHEN ClaimMovementTypeCode='ALA' then totalPaidUSD else 0 END)*-1 as money) as [SUMMABLE_LAE_USD]
		,CAST(SUM(CASE WHEN ClaimMovementTypeCode='ALA' then totalPaidUSD else 0 END) as money) as [SUMMABLE_LAE_USD]
		,CAST(SUM(TOTALOUTSTANDINGUSD)/**-1*/ as money) as [SUMMABLE_OS_LOSS_USD]

		,CAST(SUM(CASE WHEN ClaimMovementTypeCode<>'ALA' then totalPaidOriginal else 0 END) as money)  as [SUMMABLE_LOSS_PAID] 
		--,CAST(SUM(CASE WHEN ClaimMovementTypeCode='ALA' then totalPaid else 0 END)*-1 as money) as [SUMMABLE_LAE]
		,CAST(SUM(CASE WHEN ClaimMovementTypeCode='ALA' then totalPaidOriginal  else 0 END) as money) as [SUMMABLE_LAE]
		,CAST(SUM(TOTALOUTSTANDINGOriginal )/**-1*/ as money) as [SUMMABLE_OS_LOSS]
		,'OPENBOX' as [Source]
		,'N/A' as [AdjustmentType]
		,M.financial_lob
		,M.T7_Code
		,M.T8_Code
		,M.t9_code
		,M.InsurerCode
		,M.RPT_OFF_NAME
		,solII.solvency_II_regulatory_key
		,'LSL','LYC','RIN',L3.L3,DL4M.l4,'LLON',yoa,'OPENBOX','GBP',NULL
		,RPTCURR1 = CAST( iif (R.OrigCurrCode='USD',1, RA.RATE) *( 1/RT1.RATE) AS FLOAT) 
		,NULL
		FROM EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS/*_REPORT*/ R
		  left join Mapping M on M.Contract_Reference = R.policyNumber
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
				AND L3.YearOfAccount=cast (R.YOA as char(4))  COLLATE DATABASE_DEFAULT
				AND L3.DIV_NAME=RTRIM(LTRIM(M.DIV_NAME))  COLLATE DATABASE_DEFAULT
				AND L3.DEPT_NAME=RTRIM(LTRIM(M.DEPT_NAME))  COLLATE DATABASE_DEFAULT
				AND l3.SUB_DEPT_NAME=RTRIM(LTRIM(M.SUB_DEPT_NAME)) COLLATE DATABASE_DEFAULT
		OUTER APPLY (SELECT TOP 1 * FROM  DM_DataStandard.dbo.L4Mapping DL4M WHERE  ISNULL(NULLIF(DL4M.accidentyear,'%'),ISNULL(YEAR(R.DateOfLoss),'') ) = ISNULL(YEAR(R.DateOfLoss),'')
																		AND ISNULL(NULLIF(DL4M.cat_key,'%'),coalesce(R.CatCode,'') ) = coalesce(R.CatCode,'')
																		AND ISNULL(NULLIF(DL4M.Source_System,'%'),'Openbox')= 'Openbox'  
		 ORDER BY Priority_Key DESC  ) DL4M
		--LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1 ON RT1.ISOCode COLLATE DATABASE_DEFAULT='GBP' AND RT1.JoinMonth=CAST(YEAR( accounting_Period_date) AS CHAR(4)) +'/'+  CONVERT(varchar(2), accounting_Period_date, 103)		
		
		OUTER APPLY (SELECT TOP 1 * FROM SRC_SUN_DB.dbo.SSRFCNV RA WHERE RA.sun_DB='AWA' AND RA.CODE COLLATE DATABASE_DEFAULT=R.OrigCurrCode COLLATE DATABASE_DEFAULT AND RA.period =CAST(FORMAT( dateadd(month,-1, accounting_Period_date ), 'yyyy0MM', 'en-US' ) AS INT) ORDER BY RA.UPDATED DESC) AS RA
		OUTER APPLY (SELECT TOP 1 * FROM SRC_SUN_DB.dbo.SSRFCNV RT1 WHERE RT1.sun_DB='AWA' AND RT1.CODE COLLATE DATABASE_DEFAULT='GBP' AND RT1.period =CAST(FORMAT( dateadd(month,-1, accounting_Period_date ), 'yyyy0MM', 'en-US' ) AS INT) ORDER BY RT1.UPDATED DESC) AS RT1
	
		WHERE businesstype='Assumed'
		and PolicySource='Openbox'
		group by  M.contract_NBR,M.T7_Code, yoa,isnull(year(dateofloss),yoa),solII.solvency_II_regulatory_key,dateofloss,
		--DATEADD(dd, -DAY(ClaimMovementDate) + 1, ClaimMovementDate)
		accounting_Period_date, isnull(CONVERT(nvarchar(30), dateofloss, 101)	,yoa) + isnull(CATCODE,'')
		--isnull(accounting_Period_date,DATEADD(dd, -DAY(ClaimMovementDate) + 1, ClaimMovementDate))
		,CATCODE,M.financial_lob,M.T8_Code,M.t9_code, M.insurercode,L3.L3,DL4M.l4, CAST( iif (R.OrigCurrCode='USD',1, RA.RATE) *( 1/RT1.RATE) AS FLOAT) 	,M.RPT_OFF_NAME,R.OrigCurrCode


		--- ADD TOPSIDE DATA
		INSERT INTO #CLM_LOAD
		(
				[TREATY_NBR]      ,[UNDERWRITING_YEAR]      ,[CONTRACT_NBR]      ,[TIRS_ORIG_CURR_CD]      ,[TIRS_ORIG_CURR_NAME]      ,[lob_name]      ,[AccidentYear]     ,[aslob]      ,[CLMS_PROCSS_CLM_DEPT]      ,[TIRS_UW_ASSM_CEDED_NAME]      ,[reg_date]      ,[TIRS_CLM_CD], CAT_KEY       , CatCode, [Summable_LOSS_PAID]      ,[SUMMABLE_LOSS_PAID_USD]      ,[SUMMABLE_LOSS_EXP_PAID]      ,[SUMMABLE_LOSS_EXP_PAID_USD]      ,[SUMMABLE_LAE]      ,[SUMMABLE_LAE_USD]      ,[SUMMABLE_CASH_LOSS_ADV_AMT]      ,[SUMMABLE_CASH_LOSS_ADV_AMT_USD]      ,[SUMMABLE_CASH_LOSS_REFUND]      ,[SUMMABLE_CASH_LOSS_REFUND_USD]      ,[SUMMABLE_NO_CLM_RBT]      ,[SUMMABLE_NO_CLM_RBT_USD]      ,[SUMMABLE_OS_LOSS]      ,[SUMMABLE_OS_LOSS_EXP]      ,[SUMMABLE_OS_LOSS_USD]      ,[SUMMABLE_OS_LOSS_EXP_USD]      ,[Summable_Ceded_LOSS_PAID]      ,[SUMMABLE_Ceded_LOSS_PAID_USD]      ,[SUMMABLE_Ceded_LOSS_EXP_PAID]      ,[SUMMABLE_Ceded_LOSS_EXP_PAID_USD]      ,[SUMMABLE_Ceded_LAE]      ,[SUMMABLE_Ceded_LAE_USD]      ,[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT]      ,[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD]      ,[SUMMABLE_Ceded_CASH_LOSS_REFUND]      ,[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD]      ,[SUMMABLE_Ceded_NO_CLM_RBT]      ,[SUMMABLE_Ceded_NO_CLM_RBT_USD]      ,[SUMMABLE_Ceded_OS_LOSS]      ,[SUMMABLE_Ceded_OS_LOSS_EXP]      ,[SUMMABLE_Ceded_OS_LOSS_USD]      ,[SUMMABLE_Ceded_OS_LOSS_EXP_USD]  ,[Source]    ,AdjustmentType, financial_lob,T7_code, T8_code, T9_code ,InsurerCode , RPT_OFF_NAME, solvency_II_regulatory_key,[MBU],[L01],[L02],[L03],[L04],[L06],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD],RPTCURR1,RPTCURR2
		)
		SELECT [TREATY_NBR]      ,[UNDERWRITING_YEAR]      ,[CONTRACT_NBR]      ,[TIRS_ORIG_CURR_CD]      ,[TIRS_ORIG_CURR_NAME]      ,[lob_name]      ,[AccidentYear]     ,[aslob]      ,[CLMS_PROCSS_CLM_DEPT]      ,[TIRS_UW_ASSM_CEDED_NAME]      ,[reg_date]      ,-99999,		   '-9999'       ,'' CatCode, [Summable_LOSS_PAID]      ,[SUMMABLE_LOSS_PAID_USD]      ,[SUMMABLE_LOSS_EXP_PAID]      ,[SUMMABLE_LOSS_EXP_PAID_USD]      ,[SUMMABLE_LAE]      ,[SUMMABLE_LAE_USD]      ,[SUMMABLE_CASH_LOSS_ADV_AMT]      ,[SUMMABLE_CASH_LOSS_ADV_AMT_USD]      ,[SUMMABLE_CASH_LOSS_REFUND]      ,[SUMMABLE_CASH_LOSS_REFUND_USD]      ,[SUMMABLE_NO_CLM_RBT]      ,[SUMMABLE_NO_CLM_RBT_USD]      ,[SUMMABLE_OS_LOSS]      ,[SUMMABLE_OS_LOSS_EXP]      ,[SUMMABLE_OS_LOSS_USD]      ,[SUMMABLE_OS_LOSS_EXP_USD]      ,[Summable_Ceded_LOSS_PAID]      ,[SUMMABLE_Ceded_LOSS_PAID_USD]      ,[SUMMABLE_Ceded_LOSS_EXP_PAID]      ,[SUMMABLE_Ceded_LOSS_EXP_PAID_USD]      ,[SUMMABLE_Ceded_LAE]      ,[SUMMABLE_Ceded_LAE_USD]      ,[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT]      ,[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD]      ,[SUMMABLE_Ceded_CASH_LOSS_REFUND]      ,[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD]      ,[SUMMABLE_Ceded_NO_CLM_RBT]      ,[SUMMABLE_Ceded_NO_CLM_RBT_USD]      ,[SUMMABLE_Ceded_OS_LOSS]      ,[SUMMABLE_Ceded_OS_LOSS_EXP]      ,[SUMMABLE_Ceded_OS_LOSS_USD]      ,[SUMMABLE_Ceded_OS_LOSS_EXP_USD]    ,[Source]  , adjustmenttype, financial_lob,t7_code, T8_code, T9_code ,InsurerCode , RPT_OFC_NM  , solvency_II_regulatory_key,[MBU],[L01],[L02],[L03],'' AS [L04],[L06],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD],RPTCURR1,RPTCURR2
		 FROM [EDW_PREPROD].[dbo].[RS_TIRS_CUTOFF_ADJUSTMENTS]
		 WHERE
		[Summable_LOSS_PAID]					<> 0 OR
		[SUMMABLE_LOSS_PAID_USD]				<> 0 OR
		[SUMMABLE_LOSS_EXP_PAID]				<> 0 OR
		[SUMMABLE_LOSS_EXP_PAID_USD]			<> 0 OR
		[SUMMABLE_LAE]							<> 0 OR
		[SUMMABLE_LAE_USD]						<> 0 OR	
		[SUMMABLE_CASH_LOSS_ADV_AMT]			<> 0 OR
		[SUMMABLE_CASH_LOSS_ADV_AMT_USD]		<> 0 OR
		[SUMMABLE_CASH_LOSS_REFUND]				<> 0 OR
		[SUMMABLE_CASH_LOSS_REFUND_USD]			<> 0 OR
		[SUMMABLE_NO_CLM_RBT]					<> 0 OR
		[SUMMABLE_NO_CLM_RBT_USD]				<> 0 OR
		[Summable_Ceded_LOSS_PAID]				<> 0 OR
		[SUMMABLE_Ceded_LOSS_PAID_USD]			<> 0 OR
		[SUMMABLE_Ceded_LOSS_EXP_PAID]			<> 0 OR
		[SUMMABLE_Ceded_LOSS_EXP_PAID_USD]		<> 0 OR
		[SUMMABLE_Ceded_LAE]					<> 0 OR
		[SUMMABLE_Ceded_LAE_USD]				<> 0 OR
		[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT]		<> 0 OR	
		[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD]	<> 0 OR
		[SUMMABLE_Ceded_CASH_LOSS_REFUND]		<> 0 OR	
		[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD]	<> 0 OR
		[SUMMABLE_Ceded_NO_CLM_RBT]				<> 0 OR
		[SUMMABLE_Ceded_NO_CLM_RBT_USD]			<> 0 OR
		[SUMMABLE_OS_LOSS]						<> 0 OR
        [SUMMABLE_OS_LOSS_EXP]					<> 0 OR
        [SUMMABLE_OS_LOSS_USD]					<> 0 OR
        [SUMMABLE_OS_LOSS_EXP_USD]				<> 0 OR
        [SUMMABLE_Ceded_OS_LOSS]				<> 0 OR
        [SUMMABLE_Ceded_OS_LOSS_EXP]			<> 0 OR
        [SUMMABLE_Ceded_OS_LOSS_USD]			<> 0 OR
        [SUMMABLE_Ceded_OS_LOSS_EXP_USD]		<> 0
    

		

		CREATE clustered INDEX PIndex
		ON #CLM_LOAD (CONTRACT_NBR, TIRS_ORIG_CURR_CD,LOB_NAME,AccidentYear,reg_date,TIRS_CLM_CD,AdjustmentType);

		DECLARE @CURRENT_REG_DATE DATETIME;

		SELECT @CURRENT_REG_DATE=   reg_date
		FROM  #accounting_periods P 
		where DATEADD(dd, DATEDIFF(dd, 0,getdate()), 0) between   
		DATEADD(dd, DATEDIFF(dd, 0,Accounting_Start_Date), 0)+1 and 	DATEADD(dd, DATEDIFF(dd, 0,Accounting_End_Date), 0)+1

		--Reset fields to compare older Reg Dates
		UPDATE EDW_PREPROD.[dbo].[RS_TIRS_CLAIMS_SUN4] set [MATCH_SOURCE_FLAG]=1, [unmatched_fields]=''

		


		MERGE  EDW_PREPROD.[dbo].[RS_TIRS_CLAIMS_SUN4] as T
		using #CLM_LOAD as S
		on (
		T.contract_NBR		=	S.contract_NBR and 
		T.TIRS_ORIG_CURR_CD =	S.TIRS_ORIG_CURR_CD and
		T.lob_name			=	S.lob_name and
		T.reg_date			=	S.reg_date and 
		T.TIRS_CLM_CD		=	S.TIRS_CLM_CD and
		T.AdjustmentType	=	S.AdjustmentType collate database_default and
		T.TIRS_UW_ASSM_CEDED_NAME = S.TIRS_UW_ASSM_CEDED_NAME collate database_default
		)
		WHEN MATCHED 
		and 
		( 
				isnull(T.[aslob],'')								<> isnull(S.[aslob],'')	
			OR	isnull(T.ceded_contract_NBR ,'')					<> isnull(S.ceded_contract_NBR,'')	
			OR  isnull(T.Financial_LOB,'')							<> isnull(S.Financial_LOB,'')
			OR  isnull(T.t7_code,'')								<> isnull(S.T7_Code,'')
			OR  isnull(T.t8_code,'')								<> isnull(S.T8_Code,'')
			OR  isnull(T.t9_code,'')								<> isnull(S.T9_code,'')
			OR  isnull(T.InsurerCode,'')							<> isnull(S.InsurerCode,'')
			OR	isnull(T.AccidentYear,'')							<> isnull(S.AccidentYear,'')
			OR	isnull(T.solvency_II_regulatory_key,0)				<> isnull(S.solvency_II_regulatory_key,0)	
			OR	ISNULL(T.RPT_OFC_NM,'')								<> ISNULL(S.RPT_OFF_NAME,'')

			OR	isnull(T.[MBU],'')									<> isnull(S.[MBU],'')	
			OR	isnull(T.[L01],'')									<> isnull(S.[L01],'')	
			OR	isnull(T.[L02],'')									<> isnull(S.[L02],'')	
			OR	isnull(T.[L03],'')									<> isnull(S.[L03],'')	
			OR	isnull(T.[L04],'')									<> isnull(S.[L04],'')		
			OR	isnull(T.[L06],'')									<> isnull(S.[L06],'')		
			OR	isnull(T.[L10],'')									<> isnull(S.[L10],'')		
			OR	isnull(T.[GD1],'')									<> isnull(S.[GD1],'')		
			OR	isnull(T.[RPTCURR1_CD],'')							<> isnull(S.[RPTCURR1_CD],'')	
			OR	isnull(T.[RPTCURR2_CD],'')							<> isnull(S.[RPTCURR2_CD],'')	
			OR  isnull( CAST(T.RPTCURR1  AS numeric(9,6)),0)		<> isnull( CAST(S.RPTCURR1  AS numeric(9,6)),0)	
			OR  isnull( CAST(T.RPTCURR2  AS numeric(9,6)),0)		<> isnull( CAST(S.RPTCURR2  AS numeric(9,6)),0)	
		



			OR  isnull(T.[CLMS_PROCSS_CLM_DEPT],'')					<> isnull(S.[CLMS_PROCSS_CLM_DEPT] ,'')	
			--OR  isnull(T.[TIRS_UW_ASSM_CEDED_NAME],'')				<> isnull(S.[TIRS_UW_ASSM_CEDED_NAME],'')	
			OR  isnull(T.[CatCode],'')								<> isnull(S.[CatCode] ,'')	
			OR  isnull(T.[CAT_KEY],'')								<> isnull(S.[CAT_KEY] ,'')	
			OR  isnull(T.Claim_NBR,'')								<> isnull(S.Claim_NBR,'')
			--OR  isnull(T.CLAIMLOSSDATE,'')							<> isnull(S.CLAIMLOSSDATE,'')
			OR  isnull(T.[Summable_LOSS_PAID],0)					<> isnull(S.[Summable_LOSS_PAID],0) 
			OR  isnull(T.[SUMMABLE_LOSS_PAID_USD],0)				<> isnull(S.[SUMMABLE_LOSS_PAID_USD] ,0) 
			OR  isnull(T.[SUMMABLE_LOSS_EXP_PAID],0)				<> isnull(S.[SUMMABLE_LOSS_EXP_PAID],0)
			OR  isnull(T.[SUMMABLE_LOSS_EXP_PAID_USD] ,0)			<> isnull(S.[SUMMABLE_LOSS_EXP_PAID_USD] ,0)
			OR  isnull(T.[SUMMABLE_LAE],0) 							<> isnull(S.[SUMMABLE_LAE],0)
			OR  isnull(T.[SUMMABLE_LAE_USD],0)						<> isnull(S.[SUMMABLE_LAE_USD],0) 
			OR  isnull(T.[SUMMABLE_CASH_LOSS_ADV_AMT],0)			<> isnull(S.[SUMMABLE_CASH_LOSS_ADV_AMT],0)
			OR  isnull(T.[SUMMABLE_CASH_LOSS_ADV_AMT_USD],0)		<> isnull(S.[SUMMABLE_CASH_LOSS_ADV_AMT_USD],0)	
			OR  isnull(T.[SUMMABLE_CASH_LOSS_REFUND],0)				<> isnull(S.[SUMMABLE_CASH_LOSS_REFUND],0)		
			OR  isnull(T.[SUMMABLE_CASH_LOSS_REFUND_USD],0)			<> isnull(S.[SUMMABLE_CASH_LOSS_REFUND_USD],0)	
			OR  isnull(T.[SUMMABLE_NO_CLM_RBT],0)					<> isnull(S.[SUMMABLE_NO_CLM_RBT],0)
			OR  isnull(T.[SUMMABLE_NO_CLM_RBT_USD],0)				<> isnull(S.[SUMMABLE_NO_CLM_RBT_USD],0)	
			OR  isnull(T.[SUMMABLE_OS_LOSS],0)						<> isnull(S.[SUMMABLE_OS_LOSS] ,0)
			OR  isnull(T.[SUMMABLE_OS_LOSS_EXP],0)					<> isnull(S.[SUMMABLE_OS_LOSS_EXP],0) 
			OR  isnull(T.[SUMMABLE_OS_LOSS_USD],0) 					<> isnull(S.[SUMMABLE_OS_LOSS_USD],0)
			OR  isnull(T.[SUMMABLE_OS_LOSS_EXP_USD],0) 				<> isnull(S.[SUMMABLE_OS_LOSS_EXP_USD],0)
			OR  isnull(T.[Summable_Ceded_LOSS_PAID],0) 				<> isnull(S.[Summable_Ceded_LOSS_PAID],0) 
			OR  isnull(T.[SUMMABLE_Ceded_LOSS_PAID_USD],0)			<> isnull(S.[SUMMABLE_Ceded_LOSS_PAID_USD],0)
			OR  isnull(T.[SUMMABLE_Ceded_LOSS_EXP_PAID] ,0)			<> isnull(S.[SUMMABLE_Ceded_LOSS_EXP_PAID] ,0)	
			OR  isnull(T.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD],0)		<> isnull(S.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD],0)
			OR  isnull(T.[SUMMABLE_Ceded_LAE],0)  					<> isnull(S.[SUMMABLE_Ceded_LAE],0)
			OR  isnull(T.[SUMMABLE_Ceded_LAE_USD],0)  				<> isnull(S.[SUMMABLE_Ceded_LAE_USD],0)	
			OR  isnull(T.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT] ,0)		<> isnull(S.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT] ,0)	
			OR  isnull(T.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD],0)	<> isnull(S.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD],0)	
			OR  isnull(T.[SUMMABLE_Ceded_CASH_LOSS_REFUND],0) 		<> isnull(S.[SUMMABLE_Ceded_CASH_LOSS_REFUND],0) 
			OR  isnull(T.[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD],0) 	<> isnull(S.[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD],0) 
			OR  isnull(T.[SUMMABLE_Ceded_NO_CLM_RBT],0) 			<> isnull(S.[SUMMABLE_Ceded_NO_CLM_RBT],0) 	
			OR  isnull(T.[SUMMABLE_Ceded_NO_CLM_RBT_USD],0)			<> isnull(S.[SUMMABLE_Ceded_NO_CLM_RBT_USD],0)
			OR  isnull(T.[SUMMABLE_Ceded_OS_LOSS],0)  				<> isnull(S.[SUMMABLE_Ceded_OS_LOSS],0)
			OR  isnull(T.[SUMMABLE_Ceded_OS_LOSS_EXP],0)	 		<> isnull(S.[SUMMABLE_Ceded_OS_LOSS_EXP],0) 
			OR  isnull(T.[SUMMABLE_Ceded_OS_LOSS_USD],0)			<> isnull(S.[SUMMABLE_Ceded_OS_LOSS_USD],0)
			OR  isnull(T.[SUMMABLE_Ceded_OS_LOSS_EXP_USD],0)		<> isnull(S.[SUMMABLE_Ceded_OS_LOSS_EXP_USD],0)
		)
		THEN 
		UPDATE  SET 
				
				
				 T.[aslob]								= case when   S.reg_Date = @CURRENT_REG_DATE	then S.[aslob]								else T.[aslob] end
				 ,T.ceded_contract_NBR					= case when   S.reg_Date = @CURRENT_REG_DATE	then S.ceded_contract_NBR					else T.ceded_contract_NBR end
				
				,T.Financial_LOB							= case when  S.reg_Date = @CURRENT_REG_DATE then S.Financial_LOB						else T.Financial_LOB END
             	,T.t7_code									= case when  S.reg_Date = @CURRENT_REG_DATE then S.t7_code								else T.t7_code end
				,T.t8_code									= case when  S.reg_Date = @CURRENT_REG_DATE then S.t8_code								else T.t8_code end
				,T.t9_code									= case when  S.reg_Date = @CURRENT_REG_DATE then S.t9_code								else T.t9_code end								
				,T.InsurerCode								= case when  S.reg_Date = @CURRENT_REG_DATE then S.InsurerCode							else T.InsurerCode end	


				--,T.RPT_OFC_NM								= case when  S.reg_Date = @CURRENT_REG_DATE then S.RPT_OFF_NAME							else T.RPT_OFC_NM end	

				--,T.[MBU]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[MBU]												else T.[MBU] end				
				--,T.[L01]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L01]												else T.[L01] end				
				--,T.[L02]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L02]												else T.[L02] end				
				--,T.[L03]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L03]												else T.[L03] end				
				--,T.[L04]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L04]												else T.[L04] end
				
				--,T.[L06]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L06]												else T.[L06] end				
				--,T.[L10]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L10]												else T.[L10] end				
				--,T.[GD1]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[GD1]												else T.[GD1] end				
				--,T.[RPTCURR1_CD]										= case when  S.reg_Date = @CURRENT_REG_DATE then S.[RPTCURR1_CD]										else T.[RPTCURR1_CD] end				
				--,T.[RPTCURR2_CD]										= case when  S.reg_Date = @CURRENT_REG_DATE then S.[RPTCURR2_CD]										else T.[RPTCURR2_CD] end				
					
				--,T.RPTCURR1												= case when  S.reg_Date = @CURRENT_REG_DATE then S.RPTCURR1												else T.RPTCURR1 end				
				--,T.RPTCURR2												= case when  S.reg_Date = @CURRENT_REG_DATE then S.RPTCURR2												else T.RPTCURR2 end							
				



				,T.RPT_OFC_NM											=  S.RPT_OFF_NAME	

				,T.[MBU]												=  S.[MBU]										
				,T.[L01]												=  S.[L01]						
				,T.[L02]												=  S.[L02]										
				,T.[L03]												=  S.[L03]									
				,T.[L04]												=  S.[L04]										
				
				,T.[L06]												=  S.[L06]											
				,T.[L10]												=  S.[L10]														
				,T.[GD1]												=  S.[GD1]							
				,T.[RPTCURR1_CD]										=  S.[RPTCURR1_CD]								
				,T.[RPTCURR2_CD]										=  S.[RPTCURR2_CD]											
					
				,T.RPTCURR1												=  S.RPTCURR1											
				,T.RPTCURR2												=  S.RPTCURR2										
		


				--If no cat code or current month change accidentyear else do not
				,T.AccidentYear								= case when  S.reg_Date = @CURRENT_REG_DATE
																OR
																 S.CatCode =   ''				then S.AccidentYear									else T.AccidentYear end		
				,T.[CLMS_PROCSS_CLM_DEPT]					= case when  S.reg_Date = @CURRENT_REG_DATE then S.[CLMS_PROCSS_CLM_DEPT]				else T.[CLMS_PROCSS_CLM_DEPT] end				
				,T.solvency_II_regulatory_key				= S.solvency_II_regulatory_key

			--	,T.[TIRS_UW_ASSM_CEDED_NAME]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[TIRS_UW_ASSM_CEDED_NAME]				else T.[TIRS_UW_ASSM_CEDED_NAME] end	
				
				,T.[CAT_KEY]								= case when  S.reg_Date = @CURRENT_REG_DATE 
																OR
																S.CatCode =   T.CatCode			THEN s.CAT_KEY										else T.[CAT_KEY] end
				,T.CatCode									= case when  S.reg_Date = @CURRENT_REG_DATE then S.CatCode 								else T.CatCode end	
				,T.Claim_NBR								= case when  S.reg_Date = @CURRENT_REG_DATE then S.Claim_NBR 							else T.Claim_NBR end	 
				--,T.CLAIMLOSSDATE							=  S.CLAIMLOSSDATE	
						
				,T.[Summable_LOSS_PAID]						= case when  S.reg_Date = @CURRENT_REG_DATE then S.[Summable_LOSS_PAID] 					else T.[Summable_LOSS_PAID] end							 
				,T.[SUMMABLE_LOSS_PAID_USD]					= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_LOSS_PAID_USD] 				else T.[SUMMABLE_LOSS_PAID_USD] end
				,T.[SUMMABLE_LOSS_EXP_PAID]					= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_LOSS_EXP_PAID]				else T.[SUMMABLE_LOSS_EXP_PAID]	 end
				,T.[SUMMABLE_LOSS_EXP_PAID_USD]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_LOSS_EXP_PAID_USD]			else T.[SUMMABLE_LOSS_EXP_PAID_USD] end
				,T.[SUMMABLE_LAE] 							= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_LAE] 						else T.[SUMMABLE_LAE] end
				,T.[SUMMABLE_LAE_USD]						= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_LAE_USD] 					else T.[SUMMABLE_LAE_USD] end
				,T.[SUMMABLE_CASH_LOSS_ADV_AMT]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CASH_LOSS_ADV_AMT]			else T.[SUMMABLE_CASH_LOSS_ADV_AMT]		end
				,T.[SUMMABLE_CASH_LOSS_ADV_AMT_USD]			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CASH_LOSS_ADV_AMT_USD]		else T.[SUMMABLE_CASH_LOSS_ADV_AMT_USD]		end
				,T.[SUMMABLE_CASH_LOSS_REFUND]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CASH_LOSS_REFUND]			else T.[SUMMABLE_CASH_LOSS_REFUND]		end
				,T.[SUMMABLE_CASH_LOSS_REFUND_USD]			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_CASH_LOSS_REFUND_USD]		else T.[SUMMABLE_CASH_LOSS_REFUND_USD]		end	
				,T.[SUMMABLE_NO_CLM_RBT]					= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_NO_CLM_RBT]					else T.[SUMMABLE_NO_CLM_RBT]		end
				,T.[SUMMABLE_NO_CLM_RBT_USD]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_NO_CLM_RBT_USD]				else T.[SUMMABLE_NO_CLM_RBT_USD]		end
				,T.[SUMMABLE_OS_LOSS]						= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_OS_LOSS] 					else T.[SUMMABLE_OS_LOSS] end
				,T.[SUMMABLE_OS_LOSS_EXP]					= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_OS_LOSS_EXP] 				else T.[SUMMABLE_OS_LOSS_EXP] end
				,T.[SUMMABLE_OS_LOSS_USD] 					= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_OS_LOSS_USD] 				else T.[SUMMABLE_OS_LOSS_USD] end
				,T.[SUMMABLE_OS_LOSS_EXP_USD]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_OS_LOSS_EXP_USD] 			else T.[SUMMABLE_OS_LOSS_EXP_USD] end
				,T.[Summable_Ceded_LOSS_PAID]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[Summable_Ceded_LOSS_PAID]  			else T.[Summable_Ceded_LOSS_PAID] end
				,T.[SUMMABLE_Ceded_LOSS_PAID_USD]			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_LOSS_PAID_USD]   		else T.[SUMMABLE_Ceded_LOSS_PAID_USD] end
				,T.[SUMMABLE_Ceded_LOSS_EXP_PAID]			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_LOSS_EXP_PAID]  			else T.[SUMMABLE_Ceded_LOSS_EXP_PAID] end
				,T.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD]		= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD]   		else T.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD] end
				,T.[SUMMABLE_Ceded_LAE]  					= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_LAE] 					else T.[SUMMABLE_Ceded_LAE] end 	
				,T.[SUMMABLE_Ceded_LAE_USD]  				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_LAE_USD]	 			else T.[SUMMABLE_Ceded_LAE_USD] end
				,T.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT]		= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT]	else T.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT]	end
				,T.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD]	= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD]else T.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD]	end
				,T.[SUMMABLE_Ceded_CASH_LOSS_REFUND]		= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_CASH_LOSS_REFUND]		else T.[SUMMABLE_Ceded_CASH_LOSS_REFUND]	end
				,T.[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD]	= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD]	else T.[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD]		end
				,T.[SUMMABLE_Ceded_NO_CLM_RBT]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_NO_CLM_RBT]			else T.[SUMMABLE_Ceded_NO_CLM_RBT]		end
				,T.[SUMMABLE_Ceded_NO_CLM_RBT_USD] 			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_NO_CLM_RBT_USD]		else T.[SUMMABLE_Ceded_NO_CLM_RBT_USD]		end		
				,T.[SUMMABLE_Ceded_OS_LOSS]  				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_OS_LOSS] 			else T.[SUMMABLE_Ceded_OS_LOSS]  end
				,T.[SUMMABLE_Ceded_OS_LOSS_EXP] 			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_OS_LOSS_EXP] 		else T.[SUMMABLE_Ceded_OS_LOSS_EXP] end
				,T.[SUMMABLE_Ceded_OS_LOSS_USD]  			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_OS_LOSS_USD] 		else T.[SUMMABLE_Ceded_OS_LOSS_USD] end
				,T.[SUMMABLE_Ceded_OS_LOSS_EXP_USD]			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_OS_LOSS_EXP_USD] 	else T.[SUMMABLE_Ceded_OS_LOSS_EXP_USD] end
				,T.[MATCH_SOURCE_FLAG]						= case when  S.reg_Date = @CURRENT_REG_DATE then  1										else 0 end 
		
			--  Store all the values that changed and had reg dates in prior months.  These should be reviewed and the row should be deleted in the the case that the update is approved.	
				,T.[Unmatched_Fields]=
					  CASE WHEN isnull(T.[aslob],'')					<> isnull(S.[aslob],'')						THEN 'aslob:' + isnull(T.aslob,'') + ' -> '  +  isnull(S.aslob,'')  ELSE '' END   
					+ CASE WHEN isnull(T.ceded_contract_NBR,'')			<> isnull(S.ceded_contract_NBR,'')			THEN CHAR(13)+CHAR(10)+ 'ceded_contract_NBR:' + isnull(T.ceded_contract_NBR,'') + ' -> '  +  isnull(S.ceded_contract_NBR,'')  ELSE '' END   
					+ CASE WHEN isnull(T.Financial_LOB,'')				<> isnull(S.Financial_LOB,'')				THEN CHAR(13)+CHAR(10)+ 'Financial_LOB:' + isnull(T.Financial_LOB,'') + ' -> '  +  isnull(S.Financial_LOB,'')  ELSE '' END   
					+ CASE WHEN isnull(T.t7_code,'')					<> isnull(S.t7_code,'')						THEN CHAR(13)+CHAR(10)+ 't7_code:' + isnull(T.t7_code,'') + ' -> '  +  isnull(S.T7_Code,'')  ELSE '' END
					+ CASE WHEN isnull(T.t8_code,'')					<> isnull(S.T8_Code,'')						THEN CHAR(13)+CHAR(10)+ 'T8_Code:' + isnull(T.T8_code,'') + ' -> '  +  isnull(S.T8_Code,'')  ELSE '' END   
					+ CASE WHEN isnull(T.t9_code,'')					<> isnull(S.T9_code,'')						THEN CHAR(13)+CHAR(10)+ 'T9_code:' + isnull(T.T9_code,'') + ' -> '  +  isnull(S.T9_code,'')  ELSE '' END   
				
				
					+ CASE WHEN isnull(T.InsurerCode,'')				<> isnull(S.InsurerCode,'')					THEN CHAR(13)+CHAR(10)+ 'InsurerCode:' + isnull(T.InsurerCode,'') + ' -> '  +  isnull(S.InsurerCode,'')  ELSE '' END   


					+ CASE WHEN isnull(T.RPT_OFC_NM,'')				<> isnull(S.RPT_OFF_NAME,'')					THEN CHAR(13)+CHAR(10)+ 'RPT_OFC_NM:' + isnull(T.RPT_OFC_NM,'') + ' -> '  +  isnull(S.RPT_OFF_NAME,'')  ELSE '' END   
	
					+ CASE WHEN isnull(T.[MBU],'')												<> isnull(S.[MBU],'')						THEN CHAR(13)+CHAR(10)+'MBU:' + isnull(T.[MBU],'') + ' -> '  +  isnull(S.[MBU],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L01],'')												<> isnull(S.[L01],'')						THEN CHAR(13)+CHAR(10)+'L01:' + isnull(T.[L01],'') + ' -> '  +  isnull(S.[L01],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L02],'')												<> isnull(S.[L02],'')						THEN CHAR(13)+CHAR(10)+'L02:' + isnull(T.[L02],'') + ' -> '  +  isnull(S.[L02],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L03],'')												<> isnull(S.[L03],'')						THEN CHAR(13)+CHAR(10)+'L03:' + isnull(T.[L03],'') + ' -> '  +  isnull(S.[L03],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L04],'')												<> isnull(S.[L04],'')						THEN CHAR(13)+CHAR(10)+'L04:' + isnull(T.[L04],'') + ' -> '  +  isnull(S.[L04],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L06],'')												<> isnull(S.[L06],'')						THEN CHAR(13)+CHAR(10)+'L06:' + isnull(T.[L06],'') + ' -> '  +  isnull(S.[L06],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L10],'')												<> isnull(S.[L10],'')						THEN CHAR(13)+CHAR(10)+'L10:' + isnull(T.[L10],'') + ' -> '  +  isnull(S.[L10],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[GD1],'')												<> isnull(S.[GD1],'')						THEN CHAR(13)+CHAR(10)+'GD1:' + isnull(T.[GD1],'') + ' -> '  +  isnull(S.[GD1],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[RPTCURR1_CD],'')										<> isnull(S.[RPTCURR1_CD],'')				THEN CHAR(13)+CHAR(10)+'RPTCURR1_CD:' + isnull(T.[RPTCURR1_CD],'') + ' -> '  +  isnull(S.[RPTCURR1_CD],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[RPTCURR2_CD],'')										<> isnull(S.[RPTCURR2_CD],'')				THEN CHAR(13)+CHAR(10)+'RPTCURR2_CD:' + isnull(T.[RPTCURR2_CD],'') + ' -> '  +  isnull(S.[RPTCURR2_CD],'')  ELSE '' END   		
			
			
					+ CASE WHEN isnull(CAST(T.RPTCURR1  AS numeric(9,6)),0)						<> isnull(CAST(S.RPTCURR1  AS numeric(9,6)),0)	THEN CHAR(13)+CHAR(10)+'RPTCURR1:'  + convert(varchar, isnull(T.RPTCURR1,0), 1) +  ' -> '   +  convert(varchar, isnull(S.RPTCURR1,0), 1) ELSE '' END   
					+ CASE WHEN isnull(CAST(T.RPTCURR2  AS numeric(9,6)),0)						<> isnull(CAST(S.RPTCURR2  AS numeric(9,6)),0)	THEN CHAR(13)+CHAR(10)+'RPTCURR2:'  + convert(varchar, isnull(T.RPTCURR2,0), 1) +  ' -> '   +  convert(varchar, isnull(S.RPTCURR2,0), 1) ELSE '' END   


					+ CASE WHEN isnull(T.AccidentYear,'')				<> isnull(S.AccidentYear,'')				THEN CHAR(13)+CHAR(10)+  'AccidentYear:' + isnull(T.AccidentYear,'') + ' -> '  +  isnull(S.AccidentYear,'') + ' ' ELSE '' END   

					+ CASE WHEN isnull(T.solvency_II_regulatory_key,0)	<> isnull(S.solvency_II_regulatory_key,0)	THEN CHAR(13)+CHAR(10)+ 'solvency_II_regulatory_key:' + isnull(cast (T.solvency_II_regulatory_key as varchar),'') + ' -> '  +  isnull(cast(S.solvency_II_regulatory_key as varchar),'')  ELSE '' END   
								
					+ CASE WHEN isnull(T.[CLMS_PROCSS_CLM_DEPT],'')		<> isnull(S.[CLMS_PROCSS_CLM_DEPT],'')		THEN CHAR(13)+CHAR(10)+ 'CLMS_PROCSS_CLM_DEPT:' + isnull(T.[CLMS_PROCSS_CLM_DEPT],'')		 + ' -> '	+  isnull(S.[CLMS_PROCSS_CLM_DEPT],'')  ELSE '' END   
				--	+ CASE WHEN isnull(T.[TIRS_UW_ASSM_CEDED_NAME],'')	<> isnull(S.[TIRS_UW_ASSM_CEDED_NAME],'')	THEN CHAR(13)+CHAR(10)+ 'TIRS_UW_ASSM_CEDED_NAME:' + isnull(T.[TIRS_UW_ASSM_CEDED_NAME],'') + ' -> '	+  isnull(S.[TIRS_UW_ASSM_CEDED_NAME],'')  ELSE '' END   	
					
					+ CASE WHEN isnull(T.CatCode,'')					<> isnull(S.CatCode,'')						THEN CHAR(13)+CHAR(10)+ 'CatCode:' + isnull(T.CatCode,'')								 + ' -> '	+  isnull(S.CatCode,'')  ELSE '' END   
					+ CASE WHEN isnull(T.CAT_KEY,'')					<> isnull(S.CAT_KEY,'')						THEN CHAR(13)+CHAR(10)+ 'CAT_KEY:' + isnull(T.CAT_KEY,'')								 + ' -> '	+  isnull(S.CAT_KEY,'')  ELSE '' END   


					+ CASE WHEN isnull(T.Claim_NBR,'')					<> isnull(S.Claim_NBR,'')					THEN CHAR(13)+CHAR(10)+ 'Claim_NBR:' + isnull(T.Claim_NBR,'')								 + ' -> '	+  isnull(S.Claim_NBR,'')  ELSE '' END   
					--+ CASE WHEN isnull(T.CLAIMLOSSDATE,'')			    <> isnull(S.CLAIMLOSSDATE,'')				THEN CHAR(13)+CHAR(10)+ 'CLAIMLOSSDATE:'+ CONVERT(nvarchar(30), ISNULL(T.CLAIMLOSSDATE,''), 101)		+ ' -> '  +  CONVERT(nvarchar(30), ISNULL(S.CLAIMLOSSDATE,''), 101) ELSE ''  END

								
					+ CASE WHEN isnull(T.[Summable_LOSS_PAID],0)		<> isnull(S.[Summable_LOSS_PAID],0)			THEN CHAR(13)+CHAR(10)+ 'Summable_LOSS_PAID:' + convert(varchar, isnull(T.[Summable_LOSS_PAID],0), 1) + ' -> '  +  convert(varchar, isnull(S.[Summable_LOSS_PAID],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_LOSS_PAID_USD],0)	<> isnull(S.[SUMMABLE_LOSS_PAID_USD],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_LOSS_PAID_USD:' + convert(varchar, isnull(T.[SUMMABLE_LOSS_PAID_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_LOSS_PAID_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_LOSS_EXP_PAID],0)	<> isnull(S.[SUMMABLE_LOSS_EXP_PAID],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_LOSS_EXP_PAID:' + convert(varchar, isnull(T.[SUMMABLE_LOSS_EXP_PAID],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_LOSS_EXP_PAID],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_LOSS_EXP_PAID_USD],0)<> isnull(S.[SUMMABLE_LOSS_EXP_PAID_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_LOSS_EXP_PAID_USD:' + convert(varchar, isnull(T.[SUMMABLE_LOSS_EXP_PAID_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_LOSS_EXP_PAID_USD],0), 1) ELSE '' END   
					
					
					+ CASE WHEN isnull(T.[SUMMABLE_LAE],0)					<> isnull(S.[SUMMABLE_LAE],0)				THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_LAE:' + convert(varchar, isnull(T.SUMMABLE_LAE,0), 1) + ' -> '  +  convert(varchar, isnull(S.SUMMABLE_LAE,0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_LAE_USD],0)				<> isnull(S.[SUMMABLE_LAE_USD],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_LAE_USD:' + convert(varchar, isnull(T.[SUMMABLE_LAE_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_LAE_USD],0), 1) ELSE '' END   	
				---
					+ CASE WHEN isnull(T.[SUMMABLE_CASH_LOSS_ADV_AMT],0)	<> isnull(S.[SUMMABLE_CASH_LOSS_ADV_AMT],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CASH_LOSS_ADV_AMT:' + convert(varchar, isnull(T.[SUMMABLE_CASH_LOSS_ADV_AMT],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CASH_LOSS_ADV_AMT],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CASH_LOSS_ADV_AMT_USD],0)<> isnull(S.[SUMMABLE_CASH_LOSS_ADV_AMT_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CASH_LOSS_ADV_AMT_USD:' + convert(varchar, isnull(T.[SUMMABLE_CASH_LOSS_ADV_AMT_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CASH_LOSS_ADV_AMT_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CASH_LOSS_REFUND],0)		<> isnull(S.[SUMMABLE_CASH_LOSS_REFUND],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CASH_LOSS_REFUND:' + convert(varchar, isnull(T.[SUMMABLE_CASH_LOSS_REFUND],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CASH_LOSS_REFUND],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CASH_LOSS_REFUND_USD],0)	<> isnull(S.[SUMMABLE_CASH_LOSS_REFUND_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CASH_LOSS_REFUND_USD:' + convert(varchar, isnull(T.[SUMMABLE_CASH_LOSS_REFUND_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CASH_LOSS_REFUND_USD],0), 1) ELSE '' END   		
					+ CASE WHEN isnull(T.[SUMMABLE_NO_CLM_RBT],0)			<> isnull(S.[SUMMABLE_NO_CLM_RBT],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_NO_CLM_RBT:' + convert(varchar, isnull(T.[SUMMABLE_NO_CLM_RBT],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_NO_CLM_RBT],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_NO_CLM_RBT_USD],0)		<> isnull(S.[SUMMABLE_NO_CLM_RBT_USD],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_NO_CLM_RBT_USD:' + convert(varchar, isnull(T.[SUMMABLE_NO_CLM_RBT_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_NO_CLM_RBT_USD],0), 1) ELSE '' END   
				----
				
					+ CASE WHEN isnull(T.[SUMMABLE_OS_LOSS],0)				<> isnull(S.[SUMMABLE_OS_LOSS],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_OS_LOSS:' + convert(varchar, isnull(T.[SUMMABLE_OS_LOSS],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_OS_LOSS],0), 1) ELSE '' END  
					+ CASE WHEN isnull(T.[SUMMABLE_OS_LOSS_EXP],0)			<> isnull(S.[SUMMABLE_OS_LOSS_EXP],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_OS_LOSS_EXP:' + convert(varchar, isnull(T.[SUMMABLE_OS_LOSS_EXP],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_OS_LOSS_EXP],0), 1) ELSE '' END  
					+ CASE WHEN isnull(T.[SUMMABLE_OS_LOSS_USD],0)			<> isnull(S.[SUMMABLE_OS_LOSS_USD],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_OS_LOSS_USD:' + convert(varchar, isnull(T.[SUMMABLE_OS_LOSS_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_OS_LOSS_USD],0), 1) ELSE '' END  			 
					+ CASE WHEN isnull(T.[SUMMABLE_OS_LOSS_EXP_USD],0)		<> isnull(S.[SUMMABLE_OS_LOSS_EXP_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_OS_LOSS_EXP_USD:' + convert(varchar, isnull(T.[SUMMABLE_OS_LOSS_EXP_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_OS_LOSS_EXP_USD],0), 1) ELSE '' END   
					
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_LOSS_PAID],0)			<> isnull(S.[SUMMABLE_CEDED_LOSS_PAID],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_LOSS_PAID:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_LOSS_PAID],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_LOSS_PAID],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_LOSS_PAID_USD],0)		<> isnull(S.[SUMMABLE_CEDED_LOSS_PAID_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_LOSS_PAID_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_LOSS_PAID_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_LOSS_PAID_USD],0), 1) ELSE '' END   
				
					+ CASE WHEN isnull(T.[SUMMABLE_Ceded_LOSS_EXP_PAID],0)		<> isnull(S.[SUMMABLE_Ceded_LOSS_EXP_PAID],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_Ceded_LOSS_EXP_PAID:' + convert(varchar, isnull(T.[SUMMABLE_Ceded_LOSS_EXP_PAID],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Ceded_LOSS_EXP_PAID],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD],0)		<> isnull(S.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_Ceded_LOSS_EXP_PAID_USD:' + convert(varchar, isnull(T.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD],0), 1) ELSE '' END   		
				
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_LAE],0)				<> isnull(S.[SUMMABLE_CEDED_LAE],0)				THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_LAE:' + convert(varchar, isnull(T.SUMMABLE_CEDED_LAE,0), 1) + ' -> '  +  convert(varchar, isnull(S.SUMMABLE_CEDED_LAE,0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_LAE_USD],0)			<> isnull(S.[SUMMABLE_CEDED_LAE_USD],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_LAE_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_LAE_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_LAE_USD],0), 1) ELSE '' END   	
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_OS_LOSS],0)			<> isnull(S.[SUMMABLE_CEDED_OS_LOSS],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_OS_LOSS:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_OS_LOSS],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_OS_LOSS],0), 1) ELSE '' END  
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_OS_LOSS_EXP],0)		<> isnull(S.[SUMMABLE_CEDED_OS_LOSS_EXP],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_OS_LOSS_EXP:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_OS_LOSS_EXP],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_OS_LOSS_EXP],0), 1) ELSE '' END  
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_OS_LOSS_USD],0)		<> isnull(S.[SUMMABLE_CEDED_OS_LOSS_USD],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_OS_LOSS_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_OS_LOSS_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_OS_LOSS_USD],0), 1) ELSE '' END  			 
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_OS_LOSS_EXP_USD],0)	<> isnull(S.[SUMMABLE_CEDED_OS_LOSS_EXP_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_OS_LOSS_EXP_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_OS_LOSS_EXP_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_OS_LOSS_EXP_USD],0), 1) ELSE '' END   
			
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT],0)		<> isnull(S.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_CASH_LOSS_ADV_AMT:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT_USD],0)	<> isnull(S.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_CASH_LOSS_ADV_AMT_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_CASH_LOSS_REFUND],0)		<> isnull(S.[SUMMABLE_CEDED_CASH_LOSS_REFUND],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_CASH_LOSS_REFUND:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_CASH_LOSS_REFUND],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_CASH_LOSS_REFUND],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_CASH_LOSS_REFUND_USD],0)	<> isnull(S.[SUMMABLE_CEDED_CASH_LOSS_REFUND_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_CASH_LOSS_REFUND_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_CASH_LOSS_REFUND_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_CASH_LOSS_REFUND_USD],0), 1) ELSE '' END   		
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT],0)				<> isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT],0)				THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_NO_CLM_RBT:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0)			<> isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_NO_CLM_RBT_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0), 1) ELSE '' END   

					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_OS_LOSS],0)			<> isnull(S.[SUMMABLE_CEDED_OS_LOSS],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_OS_LOSS:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_OS_LOSS],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_OS_LOSS],0), 1) ELSE '' END  
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_OS_LOSS_EXP],0)		<> isnull(S.[SUMMABLE_CEDED_OS_LOSS_EXP],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_OS_LOSS_EXP:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_OS_LOSS_EXP],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_OS_LOSS_EXP],0), 1) ELSE '' END  
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_OS_LOSS_USD],0)		<> isnull(S.[SUMMABLE_CEDED_OS_LOSS_USD],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_OS_LOSS_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_OS_LOSS_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_OS_LOSS_USD],0), 1) ELSE '' END  			 
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_OS_LOSS_EXP_USD],0)	<> isnull(S.[SUMMABLE_CEDED_OS_LOSS_EXP_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_OS_LOSS_EXP_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_OS_LOSS_EXP_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_OS_LOSS_EXP_USD],0), 1) ELSE '' END   
								
		
		when NOT MATCHED BY SOURCE
		THEN 	UPDATE  SET T.[MATCH_SOURCE_FLAG]	=0,
							T.[Unmatched_Fields]	= 'Row no longer exists in source'	
		
		WHEN NOT MATCHED BY TARGET 
		THEN INSERT (  [TREATY_NBR] ,  [UNDERWRITING_YEAR] ,ceded_contract_NBR	,  [CONTRACT_NBR] ,  [TIRS_ORIG_CURR_CD] ,  [TIRS_ORIG_CURR_NAME] ,  [lob_name] ,  [AccidentYear] ,  [aslob] ,  [CLMS_PROCSS_CLM_DEPT] ,  [TIRS_UW_ASSM_CEDED_NAME] ,  [Financial_LOB]	  ,[T7_Code]  ,[T8_Code]	  ,[T9_code] , [InsurerCode] ,  RPT_OFC_NM,		  [reg_date] ,   [TIRS_CLM_CD] ,   Claim_NBR ,  CatCode,   [CAT_KEY], /*[CLAIMLOSSDATE],*/  [Summable_LOSS_PAID] ,  [SUMMABLE_LOSS_PAID_USD] ,  [SUMMABLE_LOSS_EXP_PAID] ,  [SUMMABLE_LOSS_EXP_PAID_USD] ,  [SUMMABLE_LAE] ,  [SUMMABLE_LAE_USD] ,  [SUMMABLE_CASH_LOSS_ADV_AMT] ,  [SUMMABLE_CASH_LOSS_ADV_AMT_USD] ,  [SUMMABLE_CASH_LOSS_REFUND] ,  [SUMMABLE_CASH_LOSS_REFUND_USD] ,  [SUMMABLE_NO_CLM_RBT] ,  [SUMMABLE_NO_CLM_RBT_USD] ,  [SUMMABLE_OS_LOSS] ,  [SUMMABLE_OS_LOSS_EXP] ,  [SUMMABLE_OS_LOSS_USD] ,  [SUMMABLE_OS_LOSS_EXP_USD] ,  [Summable_Ceded_LOSS_PAID] ,  [SUMMABLE_Ceded_LOSS_PAID_USD] ,  [SUMMABLE_Ceded_LOSS_EXP_PAID] ,  [SUMMABLE_Ceded_LOSS_EXP_PAID_USD] ,  [SUMMABLE_Ceded_LAE] ,  [SUMMABLE_Ceded_LAE_USD] ,  [SUMMABLE_Ceded_CASH_LOSS_ADV_AMT] ,  [SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD] ,  [SUMMABLE_Ceded_CASH_LOSS_REFUND] ,  [SUMMABLE_Ceded_CASH_LOSS_REFUND_USD] ,  [SUMMABLE_Ceded_NO_CLM_RBT] ,  [SUMMABLE_Ceded_NO_CLM_RBT_USD] ,  [SUMMABLE_Ceded_OS_LOSS] ,  [SUMMABLE_Ceded_OS_LOSS_EXP] ,  [SUMMABLE_Ceded_OS_LOSS_USD] ,  [SUMMABLE_Ceded_OS_LOSS_EXP_USD], [SOURCE],[MBU],[L01],[L02],[L03],[L04],[L06],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD],RPTCURR1,RPTCURR2	,MATCH_SOURCE_FLAG											, adjustmenttype,	[unmatched_fields]																																			,solvency_II_regulatory_key )
			 VALUES (S.[TREATY_NBR] ,S.[UNDERWRITING_YEAR] ,S.ceded_contract_NBR,S.[CONTRACT_NBR] ,S.[TIRS_ORIG_CURR_CD] ,S.[TIRS_ORIG_CURR_NAME] ,S.[lob_name] ,S.[AccidentYear] ,S.[aslob] ,S.[CLMS_PROCSS_CLM_DEPT] ,S.[TIRS_UW_ASSM_CEDED_NAME] ,S.[Financial_lOB]	,S.[T7_Code],S.[T8_Code]	,S.[T9_code] , S.InsurerCode ,S.RPT_OFF_NAME,	S.[reg_date] , S.[TIRS_CLM_CD] , S.Claim_NBR ,S.CatCode, S.[CAT_KEY], /*S.CLAIMLOSSDATE,*/S.[Summable_LOSS_PAID] ,S.[SUMMABLE_LOSS_PAID_USD] ,S.[SUMMABLE_LOSS_EXP_PAID] ,S.[SUMMABLE_LOSS_EXP_PAID_USD] ,S.[SUMMABLE_LAE] ,S.[SUMMABLE_LAE_USD] ,S.[SUMMABLE_CASH_LOSS_ADV_AMT] ,S.[SUMMABLE_CASH_LOSS_ADV_AMT_USD] ,S.[SUMMABLE_CASH_LOSS_REFUND] ,S.[SUMMABLE_CASH_LOSS_REFUND_USD] ,S.[SUMMABLE_NO_CLM_RBT] ,S.[SUMMABLE_NO_CLM_RBT_USD] ,S.[SUMMABLE_OS_LOSS] ,S.[SUMMABLE_OS_LOSS_EXP] ,S.[SUMMABLE_OS_LOSS_USD] ,S.[SUMMABLE_OS_LOSS_EXP_USD] ,S.[Summable_Ceded_LOSS_PAID] ,S.[SUMMABLE_Ceded_LOSS_PAID_USD] ,S.[SUMMABLE_Ceded_LOSS_EXP_PAID] ,S.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD] ,S.[SUMMABLE_Ceded_LAE] ,S.[SUMMABLE_Ceded_LAE_USD] ,S.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT] ,S.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD] ,S.[SUMMABLE_Ceded_CASH_LOSS_REFUND] ,S.[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD] ,S.[SUMMABLE_Ceded_NO_CLM_RBT] ,S.[SUMMABLE_Ceded_NO_CLM_RBT_USD] ,S.[SUMMABLE_Ceded_OS_LOSS], S.[SUMMABLE_Ceded_OS_LOSS_EXP] ,S.[SUMMABLE_Ceded_OS_LOSS_USD] ,S.[SUMMABLE_Ceded_OS_LOSS_EXP_USD], [Source],[MBU],[L01],[L02],[L03],[L04],[L06],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD],RPTCURR1,RPTCURR2	,case when  S.reg_Date =  @CURRENT_REG_DATE then 1 else 0 end	, adjustmenttype,	case when  S.reg_Date =  @CURRENT_REG_DATE then '' else 'Row was added for Reg Date that is not current: '+ CONVERT(VARCHAR(10), @CURRENT_REG_DATE, 111) end	,solvency_II_regulatory_key )  ;
		
		           
		DROP TABLE #base_key
		DROP TABLE #OS_LOSS_Prep		
		DROP TABLE #OS_LOSS	
		DROP TABLE #CLM_LOAD
		DROP TABLE #accounting_periods
		 
		 
END