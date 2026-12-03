-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_populate_RS_TIRS_CUTOFF_ADJUSTMENTS


CREATE PROCEDURE dbo.usp_populate_RS_TIRS_CUTOFF_ADJUSTMENTS
AS 

	/*****************************************************************************
	**		Name:	schemaname.sproc_name
	**		Desc:	Reformat and poopulate TIRS data
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		12/04/2013	Max Gluzman		Initial Version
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
		
;with DOC_TYPE_Montly_WP as (
			SELECT *
			from  (
						SELECT		
						RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI	as CONTRACT_NBR,
						RTRIM(LTRIM(ad.curr_cd))												COLLATE Latin1_General_CI_AI	as TIRS_ORIG_CURR_CD,
						RTRIM(LTRIM(lob.desc_txt))												COLLATE Latin1_General_CI_AI	as LOB_NAME ,
						RTRIM(LTRIM(cast (ad.und_yr as varchar(4))))							COLLATE Latin1_General_CI_AI	as AccidentYear,
						cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime)					as reg_date,
						adj.AdjustedRegDate																						as adjusted_reg_date,
						RTRIM(LTRIM(DC.desc_txt))												COLLATE Latin1_General_CI_AI	as doc_Type,
						isnull(ab.prem_wr,0)																					as WRTN_PREM
						FROM  				
						src_tirs_db.dbo.acct_byline ab
						inner join SRC_TIRS_DB.dbo.acct_doc ad on ab.doc_key = ad.doc_key
						inner join edw_staging.[dbo].[TIRS_STG_ADJUSTED_ACCOUNTING_PERIOD] adj on adj.docno= AB.doc_no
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
						RTRIM(LTRIM(ad.curr_cd))												COLLATE Latin1_General_CI_AI	as TIRS_ORIG_CURR_CD,
						RTRIM(LTRIM(lob.desc_txt))												COLLATE Latin1_General_CI_AI	as LOB_NAME ,
						RTRIM(LTRIM(cast (ad.und_yr as varchar(4))))							COLLATE Latin1_General_CI_AI	as AccidentYear,
						cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime)					as reg_date,
						adj.AdjustedRegDate																						as adjusted_reg_date,
						RTRIM(LTRIM(DC.desc_txt))												COLLATE Latin1_General_CI_AI	as doc_Type,
						isnull(ab.prem_wr * xt.xch_rt,0)																		as WRTN_PREM_USD
						FROM  				
						src_tirs_db.dbo.acct_byline ab
						inner join SRC_TIRS_DB.dbo.acct_doc ad on ab.doc_key = ad.doc_key
						inner join edw_staging.[dbo].[TIRS_STG_ADJUSTED_ACCOUNTING_PERIOD] adj on adj.docno= AB.doc_no
						left outer join SRC_TIRS_DB.dbo.xrf_doc_type DC on AD.doc_type_cd=DC.doc_type_cd
						LEFT outer join SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = ab.pr_cls_cd
						LEFT outer join SRC_TIRS_DB.dbo.xrf_curr_cds AS xt ON ad.curr_cd = xt.curr_cd AND cast(isnull(ad.reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime) = xt.xch_rt_dt
						WHERE RTRIM(LTRIM(DC.desc_txt)) <>'Unearned Prem Auto Calc'
						and ad.status_flg  = 'P'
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

,Monthly_WP as (
 			SELECT  
			RTRIM(LTRIM(CAST (ad.trty_no as char(5))))								COLLATE Latin1_General_CI_AI	as TREATY_NBR,						
			RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI	as CONTRACT_NBR,
			RTRIM(LTRIM(ad.curr_cd))												COLLATE Latin1_General_CI_AI	as TIRS_ORIG_CURR_CD,
			RTRIM(LTRIM(cn.curr_nm))												COLLATE Latin1_General_CI_AI	as TIRS_ORIG_CURR_NAME,
			CASE AD.assumed_ceded_flg when 'C' then 'Ceded' when 'A' then 'Assumed' end COLLATE Latin1_General_CI_AI  as TIRS_UW_ASSM_CEDED_NAME,
			RTRIM(LTRIM(lob.desc_txt))												COLLATE Latin1_General_CI_AI	as LOB_NAME,
			RTRIM(LTRIM(tm.clm_rpt_flg))											COLLATE Latin1_General_CI_AI	as CLMS_PROCSS_CLM_DEPT,
			RTRIM(LTRIM(AM.ASLOB))													COLLATE Latin1_General_CI_AI    AS ASLOB,
			RTRIM(LTRIM(cast (ad.und_yr as varchar(4))))							COLLATE Latin1_General_CI_AI	as AccidentYear,
			cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime)					as reg_date, 
			solII.solvency_II_regulatory_key,
			adj.AdjustedRegDate																						as adjusted_reg_date,
			SUM(isnull(ab.prem_wr,0))																				as SUMMABLE_WRTN_PREM,
			SUM(isnull(ab.prem_wr * xt.xch_rt,0))																	as SUMMABLE_WRTN_PREM_USD,		 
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
			inner join edw_staging.[dbo].[TIRS_STG_ADJUSTED_ACCOUNTING_PERIOD] adj on adj.docno= AB.doc_no
			left outer join SRC_TIRS_DB.dbo.trty_master tm on tm.trty_key = ad.trty_key
			left outer join SRC_TIRS_DB.dbo.xrf_doc_type DC on AD.doc_type_cd=DC.doc_type_cd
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
			group by 
			RTRIM(LTRIM(CAST (ad.trty_no as char(5)))),
			RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4)))),
			RTRIM(LTRIM(ad.curr_cd)),
			RTRIM(LTRIM(lob.desc_txt)),
			RTRIM(LTRIM(cast (ad.und_yr as varchar(4)))),
			cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime),
			adj.AdjustedRegDate,
			RTRIM(LTRIM(cn.curr_nm)),
			CASE AD.assumed_ceded_flg when 'C' then 'Ceded' when 'A' then 'Assumed' end,
			RTRIM(LTRIM(tm.clm_rpt_flg)),AM.ASLOB,solII.solvency_II_regulatory_key

		)

		, TIRS_Accounting_Periods as ( 
			SELECT P2.accounting_period_date as reg_date, isnull(P1.accounting_period_close_date+1,'') Accounting_Start_Date, P2.accounting_period_close_date as Accounting_End_Date 
			FROM Insight.dbo.accounting_periods P2 left join
			Insight.dbo.accounting_periods P1 on P2.accounting_period_key =P1.accounting_period_key+1
		)

		, TIRS_ACCONTING_PERIOD_T2_Code as
		(
			SELECT H.contract_NBR,H.lob_name,T2_code,H.T7_CODE,[T8_Code],[T9_CODE], P.Reg_Date  FROM  TIRS_Accounting_Periods P 
			inner join edw_preprod.dbo.T_Code_history H on P.Accounting_End_Date > H.START_DATE and P.Accounting_End_Date < H.end_date
		)



,CUTOFF_LOAD as ( 
	SELECT 
	  R.TREATY_NBR ,
	  SUBSTRING(R.CONTRACT_NBR,6,4)  UNDERWRITING_YEAR ,
	  R.CONTRACT_NBR , 
	  R.TIRS_ORIG_CURR_CD , 
	  TIRS_ORIG_CURR_NAME,
	  R.lob_name ,
	  SUBSTRING(R.CONTRACT_NBR,6,4) as AccidentYear, 
	  R.reg_date,
	  R.ASLOB  , 
	  R.CLMS_PROCSS_CLM_DEPT,
	  R.TIRS_UW_ASSM_CEDED_NAME,
	  H.t2_code as [Financial_LOB],
	  H.t7_Code,
	  H.T8_code,
	  H.[T9_Code],
	  R.solvency_II_regulatory_key,
	  'CutOff' as AdjustmentType,


	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_WRTN_PREM * -1						   END,0) as MONEY) AS SUMMABLE_WRTN_PREM_ALL_DOC_TYPES ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_WRTN_PREM_USD		  * -1			   END,0) as MONEY) AS SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else isnull(DMW.[No Claims Rebate],0)  * -1	 END,0) as MONEY) AS [SUMMABLE_WRTN_PREM_No_Claims_Rebate] ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else isnull(DMWU.[No Claims Rebate],0) * -1	 END,0) as MONEY) AS [SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD] ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else isnull(DMW.[Reinstatement Premium],0) * -1 END,0) as MONEY) AS [SUMMABLE_WRTN_PREM_Reinstatement_Premium] ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else isnull(DMWU.[Reinstatement Premium],0) * -1 END,0) as MONEY) AS [SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD] ,


	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_LOSS_PAID		 * -1			  END,0) as MONEY) AS Summable_LOSS_PAID ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_LOSS_PAID_USD	 * -1			  END,0) as MONEY) AS SUMMABLE_LOSS_PAID_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_LOSS_EXP_PAID		 * -1		  END,0) as MONEY) AS SUMMABLE_LOSS_EXP_PAID , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_LOSS_EXP_PAID_USD		 * -1	  END,0) as MONEY) AS SUMMABLE_LOSS_EXP_PAID_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_LAE			 * -1			  END,0) as MONEY) AS SUMMABLE_LAE , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_LAE_USD		 * -1			  END,0) as MONEY) AS SUMMABLE_LAE_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_CASH_LOSS_ADV_AMT		 * -1	  END,0) as MONEY) AS SUMMABLE_CASH_LOSS_ADV_AMT , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_CASH_LOSS_ADV_AMT_USD	 * -1	  END,0) as MONEY) AS SUMMABLE_CASH_LOSS_ADV_AMT_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_CASH_LOSS_REFUND		 * -1	  END,0) as MONEY) AS SUMMABLE_CASH_LOSS_REFUND , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_CASH_LOSS_REFUND_USD	 * -1	  END,0) as MONEY) AS SUMMABLE_CASH_LOSS_REFUND_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_NO_CLM_RBT		 * -1			  END,0) as MONEY) AS SUMMABLE_NO_CLM_RBT , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_NO_CLM_RBT_USD	 * -1			  END,0) as MONEY) AS SUMMABLE_NO_CLM_RBT_USD , 

	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_WRTN_PREM	 * -1						else 0 END,0) as MONEY) AS SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_WRTN_PREM_USD	 * -1					else 0 END,0) as MONEY) AS SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then isnull(DMW.[No Claims Rebate],0)	 * -1			else 0 END,0) as MONEY) AS [SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate] ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then isnull(DMWU.[No Claims Rebate],0)	 * -1		else 0 END,0) as MONEY) AS [SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD] ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then isnull(DMW.[Reinstatement Premium],0) * -1		else 0 END,0) as MONEY) AS [SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium] ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then isnull(DMWU.[Reinstatement Premium],0)	 * -1	else 0 END,0) as MONEY) AS [SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD],
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_LOSS_PAID		 * -1					else 0 END,0) as MONEY) AS Summable_Ceded_LOSS_PAID ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_LOSS_PAID_USD	 * -1					else 0 END,0) as MONEY) AS SUMMABLE_Ceded_LOSS_PAID_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_LOSS_EXP_PAID	 * -1					else 0 END,0) as MONEY) AS SUMMABLE_Ceded_LOSS_EXP_PAID , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_LOSS_EXP_PAID_USD * -1				else 0 END,0) as MONEY) AS SUMMABLE_Ceded_LOSS_EXP_PAID_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_LAE				 * -1				else 0 END,0) as MONEY) AS SUMMABLE_Ceded_LAE , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_LAE_USD			 * -1				else 0 END,0) as MONEY) AS SUMMABLE_Ceded_LAE_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_CASH_LOSS_ADV_AMT	 * -1				else 0 END,0) as MONEY) AS SUMMABLE_Ceded_CASH_LOSS_ADV_AMT , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_CASH_LOSS_ADV_AMT_USD * -1			else 0 END,0) as MONEY) AS SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_CASH_LOSS_REFUND		 * -1			else 0 END,0) as MONEY) AS SUMMABLE_Ceded_CASH_LOSS_REFUND , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_CASH_LOSS_REFUND_USD	 * -1			else 0 END,0) as MONEY) AS SUMMABLE_Ceded_CASH_LOSS_REFUND_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_NO_CLM_RBT			 * -1			else 0 END,0) as MONEY) AS SUMMABLE_Ceded_NO_CLM_RBT , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_NO_CLM_RBT_USD	 * -1				else 0 END,0) as MONEY) AS SUMMABLE_Ceded_NO_CLM_RBT_USD  
	FROM Monthly_WP R
	left join DOC_TYPE_Montly_WP as DMW on DMW.CONTRACT_NBR=R.CONTRACT_NBR and DMW.TIRS_ORIG_CURR_CD=R.TIRS_ORIG_CURR_CD and DMW.LOB_NAME=R.LOB_NAME  and DMW.reg_date=R.reg_date
	left join DOC_TYPE_Montly_WP_USD as DMWU on DMWU.CONTRACT_NBR=R.CONTRACT_NBR and DMWU.TIRS_ORIG_CURR_CD=R.TIRS_ORIG_CURR_CD and DMWU.LOB_NAME=R.LOB_NAME and DMWU.reg_date=R.reg_date
	left join TIRS_ACCONTING_PERIOD_T2_Code H 
	on	R.contract_nbr=H.contract_nbr 
	and R.reg_date =H.Reg_date
	and R.lob_name	  =	H.lob_name


	union all 

	SELECT 
	R.TREATY_NBR ,
	SUBSTRING(R.CONTRACT_NBR,6,4)  UNDERWRITING_YEAR ,
	R.CONTRACT_NBR , 
	R.TIRS_ORIG_CURR_CD , 
	TIRS_ORIG_CURR_NAME,
	R.lob_name ,
	SUBSTRING(R.CONTRACT_NBR,6,4) as AccidentYear, 
	R.adjusted_reg_date as reg_date,
	R.ASLOB  , 
	R.CLMS_PROCSS_CLM_DEPT,
	R.TIRS_UW_ASSM_CEDED_NAME,
	H.t2_code as [Financial_LOB],
	H.t7_Code,
	H.[T8_code],
	H.[T9_Code],
	R.solvency_II_regulatory_key,
	'CutOff' as AdjustmentType,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_WRTN_PREM						   END,0) as MONEY)AS SUMMABLE_WRTN_PREM_ALL_DOC_TYPES ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_WRTN_PREM_USD					   END,0) as MONEY)AS SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else isnull(DMW.[No Claims Rebate],0)			   END,0) as MONEY)AS [SUMMABLE_WRTN_PREM_No_Claims_Rebate] ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else isnull(DMWU.[No Claims Rebate],0)			   END,0)as MONEY) AS [SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD] ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else isnull(DMW.[Reinstatement Premium],0)		   END,0)as MONEY) AS [SUMMABLE_WRTN_PREM_Reinstatement_Premium] ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else isnull(DMWU.[Reinstatement Premium],0)	   END,0)as MONEY) AS [SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD] ,


	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_LOSS_PAID						   END,0)as MONEY) AS Summable_LOSS_PAID ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_LOSS_PAID_USD					   END,0)as MONEY) AS SUMMABLE_LOSS_PAID_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_LOSS_EXP_PAID					   END,0)as MONEY) AS SUMMABLE_LOSS_EXP_PAID , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_LOSS_EXP_PAID_USD				   END,0)as MONEY) AS SUMMABLE_LOSS_EXP_PAID_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_LAE							   END,0)as MONEY) AS SUMMABLE_LAE , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_LAE_USD						   END,0)as MONEY) AS SUMMABLE_LAE_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_CASH_LOSS_ADV_AMT				   END,0)as MONEY) AS SUMMABLE_CASH_LOSS_ADV_AMT , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_CASH_LOSS_ADV_AMT_USD			   END,0)as MONEY) AS SUMMABLE_CASH_LOSS_ADV_AMT_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_CASH_LOSS_REFUND				   END,0)as MONEY) AS SUMMABLE_CASH_LOSS_REFUND , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_CASH_LOSS_REFUND_USD			   END,0)as MONEY) AS SUMMABLE_CASH_LOSS_REFUND_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_NO_CLM_RBT						   END,0)as MONEY) AS SUMMABLE_NO_CLM_RBT , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else R.SUMMABLE_NO_CLM_RBT_USD					   END,0)as MONEY) AS SUMMABLE_NO_CLM_RBT_USD , 

	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_WRTN_PREM							else 0 END,0)as MONEY) AS SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_WRTN_PREM_USD						else 0 END,0)as MONEY) AS SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then isnull(DMW.[No Claims Rebate],0)				else 0 END,0)as MONEY) AS [SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate] ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then isnull(DMWU.[No Claims Rebate],0)			else 0 END,0)as MONEY) AS [SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD] ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then isnull(DMW.[Reinstatement Premium],0)		else 0 END,0)as MONEY) AS [SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium] ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then isnull(DMWU.[Reinstatement Premium],0)		else 0 END,0)as MONEY) AS [SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD],
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_LOSS_PAID							else 0 END,0)as MONEY) AS Summable_Ceded_LOSS_PAID ,
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_LOSS_PAID_USD						else 0 END,0)as MONEY) AS SUMMABLE_Ceded_LOSS_PAID_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_LOSS_EXP_PAID						else 0 END,0)as MONEY) AS SUMMABLE_Ceded_LOSS_EXP_PAID , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_LOSS_EXP_PAID_USD					else 0 END,0)as MONEY) AS SUMMABLE_Ceded_LOSS_EXP_PAID_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_LAE								else 0 END,0)as MONEY) AS SUMMABLE_Ceded_LAE , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_LAE_USD							else 0 END,0)as MONEY) AS SUMMABLE_Ceded_LAE_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_CASH_LOSS_ADV_AMT					else 0 END,0)as MONEY) AS SUMMABLE_Ceded_CASH_LOSS_ADV_AMT , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_CASH_LOSS_ADV_AMT_USD				else 0 END,0)as MONEY) AS SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_CASH_LOSS_REFUND					else 0 END,0)as MONEY) AS SUMMABLE_Ceded_CASH_LOSS_REFUND , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_CASH_LOSS_REFUND_USD				else 0 END,0)as MONEY) AS SUMMABLE_Ceded_CASH_LOSS_REFUND_USD , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_NO_CLM_RBT						else 0 END,0)as MONEY) AS SUMMABLE_Ceded_NO_CLM_RBT , 
	CAST(isnull(CASE  R.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then R.SUMMABLE_NO_CLM_RBT_USD					else 0 END,0)as MONEY) AS SUMMABLE_Ceded_NO_CLM_RBT_USD  

	FROM Monthly_WP R
	left join DOC_TYPE_Montly_WP as DMW on DMW.CONTRACT_NBR=R.CONTRACT_NBR and DMW.TIRS_ORIG_CURR_CD=R.TIRS_ORIG_CURR_CD and DMW.LOB_NAME=R.LOB_NAME  and DMW.reg_date=R.reg_date
	left join DOC_TYPE_Montly_WP_USD as DMWU on DMWU.CONTRACT_NBR=R.CONTRACT_NBR and DMWU.TIRS_ORIG_CURR_CD=R.TIRS_ORIG_CURR_CD and DMWU.LOB_NAME=R.LOB_NAME and DMWU.reg_date=R.reg_date
	left join TIRS_ACCONTING_PERIOD_T2_Code H 
	on	R.contract_nbr=H.contract_nbr 
	and R.reg_date =H.Reg_date
	and R.lob_name	  =	H.lob_name
) 

MERGE  EDW_PREPROD.[dbo].[RS_TIRS_CUTOFF_ADJUSTMENTS] as T
using CUTOFF_LOAD as S
on (
T.contract_NBR		=	S.contract_NBR		and 
T.TIRS_ORIG_CURR_CD =	S.TIRS_ORIG_CURR_CD and
T.lob_name			=	S.lob_name			and
T.reg_date			=	S.reg_date			and 
--T.AccidentYear		=	S.AccidentYear		and
T.adjustmentType	=   S.adjustmenttype
)
WHEN MATCHED 
and 
( 		
			    isnull(T.[aslob],'')											<> isnull(S.[aslob],'')	
			OR  isnull(T.[CLMS_PROCSS_CLM_DEPT],'')								<> isnull(S.[CLMS_PROCSS_CLM_DEPT] ,'')	
			OR  isnull(T.[TIRS_UW_ASSM_CEDED_NAME],'')							<> isnull(S.[TIRS_UW_ASSM_CEDED_NAME],'')
			OR  isnull(T.solvency_II_regulatory_key,0)							<> isnull(S.solvency_II_regulatory_key,0)
			OR  isnull(T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0)					<> isnull(S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0)	
			OR  isnull(T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0)				<> isnull(S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0)	
			OR  isnull(T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate],0)				<> isnull(S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate],0)	
			OR  isnull(T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD],0)			<> isnull(S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD],0)	
			OR  isnull(T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium],0)			<> isnull(S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium],0)	
			OR  isnull(T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD],0)		<> isnull(S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD],0)

			OR  isnull(T.[Summable_LOSS_PAID],0)								<> isnull(S.[Summable_LOSS_PAID],0) 
			OR  isnull(T.[SUMMABLE_LOSS_PAID_USD],0)							<> isnull(S.[SUMMABLE_LOSS_PAID_USD] ,0) 
			OR  isnull(T.[SUMMABLE_LOSS_EXP_PAID],0)							<> isnull(S.[SUMMABLE_LOSS_EXP_PAID],0)
			OR  isnull(T.[SUMMABLE_LOSS_EXP_PAID_USD] ,0)						<> isnull(S.[SUMMABLE_LOSS_EXP_PAID_USD] ,0)
			OR  isnull(T.[SUMMABLE_LAE],0) 										<> isnull(S.[SUMMABLE_LAE],0)
			OR  isnull(T.[SUMMABLE_LAE_USD],0)									<> isnull(S.[SUMMABLE_LAE_USD],0) 
			OR  isnull(T.[SUMMABLE_CASH_LOSS_ADV_AMT],0)						<> isnull(S.[SUMMABLE_CASH_LOSS_ADV_AMT],0)
			OR  isnull(T.[SUMMABLE_CASH_LOSS_ADV_AMT_USD],0)					<> isnull(S.[SUMMABLE_CASH_LOSS_ADV_AMT_USD],0)	
			OR  isnull(T.[SUMMABLE_CASH_LOSS_REFUND],0)							<> isnull(S.[SUMMABLE_CASH_LOSS_REFUND],0)		
			OR  isnull(T.[SUMMABLE_CASH_LOSS_REFUND_USD],0)						<> isnull(S.[SUMMABLE_CASH_LOSS_REFUND_USD],0)	
			OR  isnull(T.[SUMMABLE_NO_CLM_RBT],0)								<> isnull(S.[SUMMABLE_NO_CLM_RBT],0)
			OR  isnull(T.[SUMMABLE_NO_CLM_RBT_USD],0)							<> isnull(S.[SUMMABLE_NO_CLM_RBT_USD],0)	


			OR  isnull(T.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES],0)			<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES],0)
			OR  isnull(T.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD],0)		<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD],0)
			OR  isnull(T.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate],0)			<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate],0)	
			OR  isnull(T.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD],0)		<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD],0)
			OR  isnull(T.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium],0)	<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium],0)
			OR  isnull(T.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD],0)<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD],0)

			OR  isnull(T.[Summable_Ceded_LOSS_PAID],0) 							<> isnull(S.[Summable_Ceded_LOSS_PAID],0) 
			OR  isnull(T.[SUMMABLE_Ceded_LOSS_PAID_USD],0)						<> isnull(S.[SUMMABLE_Ceded_LOSS_PAID_USD],0)
			OR  isnull(T.[SUMMABLE_Ceded_LOSS_EXP_PAID] ,0)						<> isnull(S.[SUMMABLE_Ceded_LOSS_EXP_PAID] ,0)	
			OR  isnull(T.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD],0)					<> isnull(S.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD],0)
			OR  isnull(T.[SUMMABLE_Ceded_LAE],0)  								<> isnull(S.[SUMMABLE_Ceded_LAE],0)
			OR  isnull(T.[SUMMABLE_Ceded_LAE_USD],0)  							<> isnull(S.[SUMMABLE_Ceded_LAE_USD],0)	
			OR  isnull(T.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT] ,0)					<> isnull(S.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT] ,0)	
			OR  isnull(T.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD],0)				<> isnull(S.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD],0)	
			OR  isnull(T.[SUMMABLE_Ceded_CASH_LOSS_REFUND],0) 					<> isnull(S.[SUMMABLE_Ceded_CASH_LOSS_REFUND],0) 
			OR  isnull(T.[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD],0) 				<> isnull(S.[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD],0) 
			OR  isnull(T.[SUMMABLE_Ceded_NO_CLM_RBT],0) 						<> isnull(S.[SUMMABLE_Ceded_NO_CLM_RBT],0) 	
			OR  isnull(T.[SUMMABLE_Ceded_NO_CLM_RBT_USD],0)						<> isnull(S.[SUMMABLE_Ceded_NO_CLM_RBT_USD],0)
)THEN 
		UPDATE  SET T.[MATCH_SOURCE_FLAG]= 0 , 
		T.solvency_II_regulatory_key=S.solvency_II_regulatory_key,
		T.[Unmatched_Fields]=
				  CASE WHEN isnull(T.[aslob],'')											<> isnull(S.[aslob],'')						THEN CHAR(13)+CHAR(10)+ 'aslob:' + isnull(T.aslob,'') + ' -> '  +  isnull(S.aslob,'')  ELSE '' END   
				+ CASE WHEN isnull(T.[CLMS_PROCSS_CLM_DEPT],'')								<> isnull(S.[CLMS_PROCSS_CLM_DEPT] ,'')		THEN CHAR(13)+CHAR(10)+ 'CLMS_PROCSS_CLM_DEPT:' + isnull(T.CLMS_PROCSS_CLM_DEPT,'') + ' -> '  +  isnull(S.CLMS_PROCSS_CLM_DEPT,'') ELSE '' END   
				+ CASE WHEN isnull(T.[TIRS_UW_ASSM_CEDED_NAME],'')							<> isnull(S.[TIRS_UW_ASSM_CEDED_NAME],'')	THEN CHAR(13)+CHAR(10)+ 'TIRS_UW_ASSM_CEDED_NAME:' + isnull(T.[TIRS_UW_ASSM_CEDED_NAME],'') + ' -> '  +  isnull(S.[TIRS_UW_ASSM_CEDED_NAME],'') ELSE '' END   
				+ CASE WHEN isnull(T.solvency_II_regulatory_key,0)							<> isnull(S.solvency_II_regulatory_key,0)	THEN CHAR(13)+CHAR(10)+ 'solvency_II_regulatory_key:' + isnull(cast(T.solvency_II_regulatory_key as varchar),'') + ' -> '  +  isnull(cast(S.solvency_II_regulatory_key as varchar),'') ELSE '' END  
				+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0)					<> isnull(S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0)				THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_WRTN_PREM_ALL_DOC_TYPES:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0)				<> isnull(S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate],0)				<> isnull(S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_WRTN_PREM_No_Claims_Rebate:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD],0)			<> isnull(S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium],0)			<> isnull(S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_WRTN_PREM_Reinstatement_Premium:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium],0), 1) ELSE '' END   	
				+ CASE WHEN isnull(T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD],0)		<> isnull(S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD:' + convert(varchar, isnull(T.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD],0), 1) ELSE '' END  		
				
				+ CASE WHEN isnull(T.[Summable_LOSS_PAID],0)								<> isnull(S.[Summable_LOSS_PAID],0)				THEN CHAR(13)+CHAR(10)+ 'Summable_LOSS_PAID:' + convert(varchar, isnull(T.[Summable_LOSS_PAID],0), 1) + ' -> '  +  convert(varchar, isnull(S.[Summable_LOSS_PAID],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_LOSS_PAID_USD],0)							<> isnull(S.[SUMMABLE_LOSS_PAID_USD],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_LOSS_PAID_USD:' + convert(varchar, isnull(T.[SUMMABLE_LOSS_PAID_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_LOSS_PAID_USD],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_LOSS_EXP_PAID],0)							<> isnull(S.[SUMMABLE_LOSS_EXP_PAID],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_LOSS_EXP_PAID:' + convert(varchar, isnull(T.[SUMMABLE_LOSS_EXP_PAID],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_LOSS_EXP_PAID],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_LOSS_EXP_PAID_USD],0)						<> isnull(S.[SUMMABLE_LOSS_EXP_PAID_USD],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_LOSS_EXP_PAID_USD:' + convert(varchar, isnull(T.[SUMMABLE_LOSS_EXP_PAID_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_LOSS_EXP_PAID_USD],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_LAE],0)										<> isnull(S.[SUMMABLE_LAE],0)					THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_LAE:' + convert(varchar, isnull(T.SUMMABLE_LAE,0), 1) + ' -> '  +  convert(varchar, isnull(S.SUMMABLE_LAE,0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_LAE_USD],0)									<> isnull(S.[SUMMABLE_LAE_USD],0)				THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_LAE_USD:' + convert(varchar, isnull(T.[SUMMABLE_LAE_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_LAE_USD],0), 1) ELSE '' END   	
				+ CASE WHEN isnull(T.[SUMMABLE_CASH_LOSS_ADV_AMT],0)						<> isnull(S.[SUMMABLE_CASH_LOSS_ADV_AMT],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CASH_LOSS_ADV_AMT:' + convert(varchar, isnull(T.[SUMMABLE_CASH_LOSS_ADV_AMT],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CASH_LOSS_ADV_AMT],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CASH_LOSS_ADV_AMT_USD],0)					<> isnull(S.[SUMMABLE_CASH_LOSS_ADV_AMT_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CASH_LOSS_ADV_AMT_USD:' + convert(varchar, isnull(T.[SUMMABLE_CASH_LOSS_ADV_AMT_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CASH_LOSS_ADV_AMT_USD],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CASH_LOSS_REFUND],0)							<> isnull(S.[SUMMABLE_CASH_LOSS_REFUND],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CASH_LOSS_REFUND:' + convert(varchar, isnull(T.[SUMMABLE_CASH_LOSS_REFUND],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CASH_LOSS_REFUND],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CASH_LOSS_REFUND_USD],0)						<> isnull(S.[SUMMABLE_CASH_LOSS_REFUND_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CASH_LOSS_REFUND_USD:' + convert(varchar, isnull(T.[SUMMABLE_CASH_LOSS_REFUND_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CASH_LOSS_REFUND_USD],0), 1) ELSE '' END   		
				+ CASE WHEN isnull(T.[SUMMABLE_NO_CLM_RBT],0)								<> isnull(S.[SUMMABLE_NO_CLM_RBT],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_NO_CLM_RBT:' + convert(varchar, isnull(T.[SUMMABLE_NO_CLM_RBT],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_NO_CLM_RBT],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_NO_CLM_RBT_USD],0)							<> isnull(S.[SUMMABLE_NO_CLM_RBT_USD],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_NO_CLM_RBT_USD:' + convert(varchar, isnull(T.[SUMMABLE_NO_CLM_RBT_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_NO_CLM_RBT_USD],0), 1) ELSE '' END   
				

				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_LOSS_PAID],0)			<> isnull(S.[SUMMABLE_CEDED_LOSS_PAID],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_LOSS_PAID:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_LOSS_PAID],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_LOSS_PAID],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_LOSS_PAID_USD],0)		<> isnull(S.[SUMMABLE_CEDED_LOSS_PAID_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_LOSS_PAID_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_LOSS_PAID_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_LOSS_PAID_USD],0), 1) ELSE '' END   
				
				+ CASE WHEN isnull(T.[SUMMABLE_Ceded_LOSS_EXP_PAID],0)		<> isnull(S.[SUMMABLE_Ceded_LOSS_EXP_PAID],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_Ceded_LOSS_EXP_PAID:' + convert(varchar, isnull(T.[SUMMABLE_Ceded_LOSS_EXP_PAID],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Ceded_LOSS_EXP_PAID],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD],0)		<> isnull(S.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_Ceded_LOSS_EXP_PAID_USD:' + convert(varchar, isnull(T.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD],0), 1) ELSE '' END   		
				
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_LAE],0)				<> isnull(S.[SUMMABLE_CEDED_LAE],0)				THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_LAE:' + convert(varchar, isnull(T.SUMMABLE_CEDED_LAE,0), 1) + ' -> '  +  convert(varchar, isnull(S.SUMMABLE_CEDED_LAE,0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_LAE_USD],0)			<> isnull(S.[SUMMABLE_CEDED_LAE_USD],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_LAE_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_LAE_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_LAE_USD],0), 1) ELSE '' END   	
			
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT],0)		<> isnull(S.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_CASH_LOSS_ADV_AMT:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT_USD],0)	<> isnull(S.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_CASH_LOSS_ADV_AMT_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT_USD],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_CASH_LOSS_REFUND],0)		<> isnull(S.[SUMMABLE_CEDED_CASH_LOSS_REFUND],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_CASH_LOSS_REFUND:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_CASH_LOSS_REFUND],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_CASH_LOSS_REFUND],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_CASH_LOSS_REFUND_USD],0)	<> isnull(S.[SUMMABLE_CEDED_CASH_LOSS_REFUND_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_CASH_LOSS_REFUND_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_CASH_LOSS_REFUND_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_CASH_LOSS_REFUND_USD],0), 1) ELSE '' END   		
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT],0)				<> isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT],0)				THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_NO_CLM_RBT:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0)			<> isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_NO_CLM_RBT_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0), 1) ELSE '' END   


				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES],0)			<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD],0)		<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate],0)			<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD],0)		<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium],0)	<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD],0)<> isnull(S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD],0), 1) ELSE '' END   


				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_LAE],0)				<> isnull(S.[SUMMABLE_CEDED_LAE],0)				THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_LAE:' + convert(varchar, isnull(T.SUMMABLE_CEDED_LAE,0), 1) + ' -> '  +  convert(varchar, isnull(S.SUMMABLE_CEDED_LAE,0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_LAE_USD],0)			<> isnull(S.[SUMMABLE_CEDED_LAE_USD],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_LAE_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_LAE_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_LAE_USD],0), 1) ELSE '' END   	


				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT],0)		<> isnull(S.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_CASH_LOSS_ADV_AMT:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT_USD],0)	<> isnull(S.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_CASH_LOSS_ADV_AMT_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_CASH_LOSS_ADV_AMT_USD],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_CASH_LOSS_REFUND],0)		<> isnull(S.[SUMMABLE_CEDED_CASH_LOSS_REFUND],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_CASH_LOSS_REFUND:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_CASH_LOSS_REFUND],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_CASH_LOSS_REFUND],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_CASH_LOSS_REFUND_USD],0)	<> isnull(S.[SUMMABLE_CEDED_CASH_LOSS_REFUND_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_CASH_LOSS_REFUND_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_CASH_LOSS_REFUND_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_CASH_LOSS_REFUND_USD],0), 1) ELSE '' END   		
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT],0)				<> isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT],0)				THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_NO_CLM_RBT:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT],0), 1) ELSE '' END   
				+ CASE WHEN isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0)			<> isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_NO_CLM_RBT_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0), 1) ELSE '' END   

	
WHEN NOT MATCHED BY TARGET 
	THEN INSERT ([TREATY_NBR] ,[UNDERWRITING_YEAR] ,[CONTRACT_NBR] ,[TIRS_ORIG_CURR_CD] ,[TIRS_ORIG_CURR_NAME] ,[lob_name] ,[AccidentYear]  ,[aslob]  ,[CLMS_PROCSS_CLM_DEPT] ,[TIRS_UW_ASSM_CEDED_NAME] ,[reg_date] , [SUMMABLE_WRTN_PREM_ALL_DOC_TYPES] ,[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD] ,[SUMMABLE_WRTN_PREM_No_Claims_Rebate] ,[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD] ,[SUMMABLE_WRTN_PREM_Reinstatement_Premium] ,[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD], [Summable_LOSS_PAID] ,[SUMMABLE_LOSS_PAID_USD] ,[SUMMABLE_LOSS_EXP_PAID] ,[SUMMABLE_LOSS_EXP_PAID_USD] ,[SUMMABLE_LAE] ,[SUMMABLE_LAE_USD] ,[SUMMABLE_CASH_LOSS_ADV_AMT] ,[SUMMABLE_CASH_LOSS_ADV_AMT_USD] ,[SUMMABLE_CASH_LOSS_REFUND] ,[SUMMABLE_CASH_LOSS_REFUND_USD] ,[SUMMABLE_NO_CLM_RBT] ,[SUMMABLE_NO_CLM_RBT_USD] , [SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES] ,[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD] ,[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate] ,[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD] ,[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium] ,[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD] , [Summable_Ceded_LOSS_PAID] ,[SUMMABLE_Ceded_LOSS_PAID_USD] ,[SUMMABLE_Ceded_LOSS_EXP_PAID] ,[SUMMABLE_Ceded_LOSS_EXP_PAID_USD] ,[SUMMABLE_Ceded_LAE] ,[SUMMABLE_Ceded_LAE_USD] ,[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT] ,[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD] ,[SUMMABLE_Ceded_CASH_LOSS_REFUND] ,[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD] ,[SUMMABLE_Ceded_NO_CLM_RBT] ,[SUMMABLE_Ceded_NO_CLM_RBT_USD] ,[SOURCE],[MATCH_SOURCE_FLAG], [AdjustmentType],financial_lob,T7_code, T8_code, T9_Code,solvency_II_regulatory_key)
	 VALUES (S.[TREATY_NBR] ,S.[UNDERWRITING_YEAR] ,S.[CONTRACT_NBR] ,S.[TIRS_ORIG_CURR_CD] ,S.[TIRS_ORIG_CURR_NAME] ,S.[lob_name] ,S.[AccidentYear] ,S.[aslob] ,S.[CLMS_PROCSS_CLM_DEPT] ,S.[TIRS_UW_ASSM_CEDED_NAME] ,S.[reg_date] , S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES] ,S.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD] ,S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate] ,S.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD] ,S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium] ,S.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD], S.[Summable_LOSS_PAID] ,S.[SUMMABLE_LOSS_PAID_USD] ,S.[SUMMABLE_LOSS_EXP_PAID] ,S.[SUMMABLE_LOSS_EXP_PAID_USD] ,S.[SUMMABLE_LAE] ,S.[SUMMABLE_LAE_USD] ,S.[SUMMABLE_CASH_LOSS_ADV_AMT] ,S.[SUMMABLE_CASH_LOSS_ADV_AMT_USD] ,S.[SUMMABLE_CASH_LOSS_REFUND] ,S.[SUMMABLE_CASH_LOSS_REFUND_USD] ,S.[SUMMABLE_NO_CLM_RBT] ,S.[SUMMABLE_NO_CLM_RBT_USD] , S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES] ,S.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD] ,S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate] ,S.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD] ,S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium] ,S.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD] , S.[Summable_Ceded_LOSS_PAID] ,S.[SUMMABLE_Ceded_LOSS_PAID_USD] ,S.[SUMMABLE_Ceded_LOSS_EXP_PAID] ,S.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD] ,S.[SUMMABLE_Ceded_LAE] ,S.[SUMMABLE_Ceded_LAE_USD] ,S.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT] ,S.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD] ,S.[SUMMABLE_Ceded_CASH_LOSS_REFUND] ,S.[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD] ,S.[SUMMABLE_Ceded_NO_CLM_RBT] ,S.[SUMMABLE_Ceded_NO_CLM_RBT_USD],'TIRS' ,1,S.AdjustmentType,S.financial_lob,S.T7_CODE,S.T8_Code, S.T9_Code, S.solvency_II_regulatory_key) ;


						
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

