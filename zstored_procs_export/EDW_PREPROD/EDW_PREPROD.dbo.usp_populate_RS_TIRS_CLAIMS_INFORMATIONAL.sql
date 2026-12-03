-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_populate_RS_TIRS_CLAIMS_INFORMATIONAL




CREATE PROCEDURE dbo.usp_populate_RS_TIRS_CLAIMS_INFORMATIONAL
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

			
		SELECT P2.accounting_period_date as reg_date, isnull(P1.accounting_period_close_date+1,'') Accounting_Start_Date, P2.accounting_period_close_date as Accounting_End_Date 
		into #accounting_periods FROM Insight.dbo.accounting_periods P2 left join
		Insight.dbo.accounting_periods P1 on P2.accounting_period_key =P1.accounting_period_key+1;


		--, L04_data AS (
		  SELECT H.TIRS_CLM_CD, H.CAT_KEY, H.CatCode,H.AccidentYear, H.L04, P.reg_date 
		   INTO #L04_data
		   FROM #accounting_periods P
		  	inner join edw_preprod.dbo.TIRS_CATCODE_HISTORY H on P.Accounting_End_Date > H.START_DATE and P.Accounting_End_Date < H.end_date
		--)

		CREATE clustered INDEX PIndex
		ON #L04_data (TIRS_CLM_CD,reg_date)

	--	;with CLM_LOSS_PAID_OSLR as (
			SELECT 
			RTRIM(LTRIM(cast(tm.trty_no as varchar(5))))				COLLATE Latin1_General_CI_AI						as TREATY_NBR,
			RTRIM(LTRIM(cast (tm.und_yr as varchar(4))))				COLLATE Latin1_General_CI_AI						as UNDERWRITING_YEAR,
			RTRIM(LTRIM(CAST (tm.trty_no as char(5)) 
			+ cast (tm.und_yr as char(4))))								COLLATE Latin1_General_CI_AI						as CONTRACT_NBR,
			RTRIM(LTRIM(CAST (ceded_tm.trty_no as char(5)) + cast (ceded_tm.und_yr as char(4))))COLLATE Latin1_General_CI_AI	as CEDED_CONTRACT_NBR, 
			ISNULL(RTRIM(LTRIM(ct.curr_cd)),RTRIM(LTRIM(claim.curr_cd)))COLLATE Latin1_General_CI_AI						as TIRS_ORIG_CURR_CD,
			RTRIM(LTRIM(cn.curr_nm))									COLLATE Latin1_General_CI_AI						as TIRS_ORIG_CURR_NAME,
			RTRIM(LTRIM(lob.desc_txt))									COLLATE Latin1_General_CI_AI						as TIRS_LOB_NAME,
			cast (YEAR(	cast(claim.loss_dt as datetime)) as varchar(4)) COLLATE Latin1_General_CI_AI						AS AccidentYear, 
			cast(isnull(ct.reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, claim.create_dt), 0)) as datetime)					 	as REG_DATE,
			RTRIM(LTRIM(AM.ASLOB))								COLLATE Latin1_General_CI_AI								AS ASLOB,
			--RTRIM(LTRIM(tm.clm_rpt_flg))								COLLATE Latin1_General_CI_AI						as CLMS_PROCSS_CLM_DEPT,
			CAST(claim.loss_dt as datetime)																					AS ClaimLossDate,		
			CASE Ct.assumed_ceded_flg 
				when 'C' then 'Ceded' when 'A'
				then 'Assumed'
			end															COLLATE Latin1_General_CI_AI						as TIRS_UW_ASSM_CEDED_NAME,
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
			INTO #CLM_LOSS_PAID_OSLR
			FROM src_tirs_db.dbo.claim
			inner JOIN src_tirs_db.dbo.claim_trans ct ON ct.clm_key = claim.clm_key
			LEFT OUTER JOIN src_tirs_db.dbo.trty_master tm on tm.trty_key = claim.trty_key
			left outer join SRC_TIRS_DB.dbo.trty_master ceded_tm on ceded_tm.trty_key = ct.Ceded_trty_key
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
			where RTRIM(LTRIM(cc.desc_txt))	   in ('Informational Only', 'Sub Claim')  

		--)


		
		CREATE clustered INDEX PIndex
		ON #CLM_LOSS_PAID_OSLR (TIRS_ORIG_CURR_CD,reg_date,contract_nbr,TIRS_LOB_NAME)
				

		;with TIRS_ACCONTING_PERIOD_T2_Code as
		(
			SELECT H.contract_NBR,H.RPT_OFF_NAME, TIM.[InsurerCode], H.lob_name, T2_code,T7_CODE,[T8_CODE],[T9_CODE],CLMS_PROCSS_CLM_DEPT, P.Reg_Date,[MBU],[L01],[L02],[L03],[L06],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD]  
			 FROM  #accounting_periods P 
			inner join edw_preprod.dbo.T_Code_history H on P.Accounting_End_Date > H.START_DATE and P.Accounting_End_Date < H.end_date
			left join edw_staging..[TIRS_InsurerCodeMapping] TIM on H.RPT_OFF_NAME= TIM.[rpt_ofc_nm]
		)



		--,CLM_LOAD AS ( 
			SELECT P.TREATY_NBR, P.underwriting_YEAR, P.CONTRACT_NBR, P.CEDED_CONTRACT_NBR,
			P.TIRS_ORIG_CURR_CD ,P.TIRS_ORIG_CURR_NAME,P.TIRS_LOB_NAME as lob_name, l04_data.AccidentYear --,P.AccidentYear
			, P.aslob, H.CLMS_PROCSS_CLM_DEPT, P.TIRS_UW_ASSM_CEDED_NAME, 
			P.Reg_Date, P.Claim_NBR, P.TIRS_CLM_CD,--P.CAT_KEY,P.CatCode,
			L04_data.CAT_KEY, L04_data.CatCode,
			 solvency_II_regulatory_key,
			[MBU],[L01],[L02],[L03], L04_data.L04, [L06],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD],RPTCURR1 = 1/RT1.ExchangeRate ,RPTCURR2= 1/RT2.ExchangeRate,
			CAST(ISNULL(CASE  P.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else P.SUMMABLE_LOSS_PAID END,0) as money) AS Summable_LOSS_PAID , 
			CAST(ISNULL(CASE  P.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else P.SUMMABLE_LOSS_PAID_USD END,0)as money) AS SUMMABLE_LOSS_PAID_USD , 

			CAST(ISNULL(CASE  P.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else P.SUMMABLE_LAE END,0) as money)AS SUMMABLE_LAE , 
			CAST(ISNULL(CASE  P.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else P.SUMMABLE_LAE_USD END,0)as money) AS SUMMABLE_LAE_USD , 

			CAST(ISNULL(CASE  P.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else SUMMABLE_OS_LOSS END,0)as money) AS SUMMABLE_OS_LOSS , 
			CAST(ISNULL(CASE  P.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else SUMMABLE_OS_LOSS_EXP END,0)as money) AS SUMMABLE_OS_LOSS_EXP , 
			CAST(ISNULL(CASE  P.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else SUMMABLE_OS_LOSS * RA.EXCHANGE_RATE  END,0)as money) AS SUMMABLE_OS_LOSS_USD , 
			CAST(ISNULL(CASE  P.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then 0 else SUMMABLE_OS_LOSS_EXP * RA.EXCHANGE_RATE  END,0)as money) AS SUMMABLE_OS_LOSS_EXP_USD,

			CAST(ISNULL(CASE  P.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then P.Summable_LOSS_PAID							else 0 END,0)as money) AS SUMMABLE_Ceded_LOSS_PAID , 
			CAST(ISNULL(CASE  P.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then P.SUMMABLE_LOSS_PAID_USD						else 0  END,0)as money) AS SUMMABLE_Ceded_LOSS_PAID_USD , 

			CAST(ISNULL(CASE  P.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then P.SUMMABLE_LAE									else 0 END,0)as money) AS SUMMABLE_Ceded_LAE , 
			CAST(ISNULL(CASE  P.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then P.SUMMABLE_LAE_USD								else 0 END,0)as money) AS SUMMABLE_Ceded_LAE_USD ,

			CAST(ISNULL(CASE  P.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then SUMMABLE_OS_LOSS								else 0 END,0)as money) AS SUMMABLE_Ceded_OS_LOSS , 
			CAST(ISNULL(CASE  P.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then SUMMABLE_OS_LOSS_EXP							else 0 END,0)as money) AS SUMMABLE_Ceded_OS_LOSS_EXP , 
			CAST(ISNULL(CASE  P.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then SUMMABLE_OS_LOSS * RA.EXCHANGE_RATE				else 0 END,0)as money) AS SUMMABLE_Ceded_OS_LOSS_USD , 
			CAST(ISNULL(CASE  P.TIRS_UW_ASSM_CEDED_NAME  WHEN 'CEDED' then SUMMABLE_OS_LOSS_EXP * RA.EXCHANGE_RATE			else 0 END,0)as money) AS SUMMABLE_Ceded_OS_LOSS_EXP_USD 

			 ,H.t2_code as financial_lob,H.T7_CODE,H.T8_code,H.[T9_CODE],H.[InsurerCode], H.RPT_OFF_NAME
			 into #CLM_LOAD
			 FROM #CLM_LOSS_PAID_OSLR P
			left join EDW_PREPROD.dbo.EDW_TIRS_ROE RA on P.TIRS_ORIG_CURR_CD =RA.TIRS_CURRENCY_CODE
			and P.reg_date=RA.K1PERIOD_OF_TIME
			left join TIRS_ACCONTING_PERIOD_T2_Code H 
			on	P.contract_nbr=H.contract_nbr 
			and P.reg_date =H.Reg_date
			and P.TIRS_LOB_NAME =H.lob_name
			LEFT JOIN #L04_data L04_data ON L04_data.TIRS_CLM_CD=P.TIRS_CLM_CD  AND l04_data.reg_date=P.reg_date --AND P.TIRS_CLM_CD <> P.Treaty_NBR
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1 ON RT1.ISOCode COLLATE DATABASE_DEFAULT=[RPTCURR1_CD] AND RT1.JoinMonth=CAST(YEAR( P.reg_date) AS CHAR(4)) +'/'+  CONVERT(varchar(2),  P.reg_date, 103)
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT2 ON RT2.ISOCode COLLATE DATABASE_DEFAULT=[RPTCURR2_CD] AND RT2.JoinMonth=CAST(YEAR( P.reg_date) AS CHAR(4)) +'/'+  CONVERT(varchar(2),  P.reg_date, 103)
				--OUTER APPLY (SELECT TOP 1 * FROM  DM_DataStandard.dbo.L4Mapping DL4M WHERE  ISNULL(NULLIF(DL4M.accidentyear,'%'),ISNULL(YEAR(P.CLAIMLOSSDATE),'') ) = ISNULL(YEAR(P.CLAIMLOSSDATE),'')
				--																AND ISNULL(NULLIF(DL4M.cat_key,'%'),coalesce(P.CAT_KEY,'') ) = coalesce(P.CAT_KEY,'')
				--																AND ISNULL(NULLIF(DL4M.Source_System,'%'),'TIRS')= 'TIRS'  
				-- ORDER BY Priority_Key DESC  ) DL4M

		--) 

						
		DECLARE @CURRENT_REG_DATE DATETIME;
		SELECT @CURRENT_REG_DATE=   reg_date
		FROM  #accounting_periods P 
		where DATEADD(dd, DATEDIFF(dd, 0,getdate()), 0) between   
		DATEADD(dd, DATEDIFF(dd, 0,Accounting_Start_Date), 0)+1 and 	DATEADD(dd, DATEDIFF(dd, 0,Accounting_End_Date), 0)+1


		--Reset fields to compare older Reg Dates
		UPDATE EDW_PREPROD.[dbo].[RS_TIRS_CLAIMS_INFORMATIONAL] set [MATCH_SOURCE_FLAG]=1, [unmatched_fields]=''


		MERGE  EDW_PREPROD.[dbo].[RS_TIRS_CLAIMS_INFORMATIONAL] as T
		using #CLM_LOAD as S
		on (
		T.contract_NBR		=	S.contract_NBR and 
		T.TIRS_ORIG_CURR_CD =	S.TIRS_ORIG_CURR_CD and
		T.lob_name			=	S.lob_name and
		T.reg_date			=	S.reg_date and 
		T.TIRS_CLM_CD		=	S.TIRS_CLM_CD  and
		T.TIRS_UW_ASSM_CEDED_NAME = S.TIRS_UW_ASSM_CEDED_NAME
		)
		WHEN MATCHED 
		and 
		( 
			    isnull(T.[aslob],'')							<> isnull(S.[aslob],'')	
			OR	isnull(T.ceded_contract_NBR,'')					<> isnull(S.ceded_contract_NBR,'')	
			OR  isnull(T.Financial_LOB,'')						<> isnull(S.Financial_LOB,'')
			OR	isnull(T.AccidentYear,'')						<> isnull(S.AccidentYear,'')
			OR  isnull(T.t7_code,'')							<> isnull(S.T7_Code,'')
			OR  isnull(T.t8_code,'')							<> isnull(S.T8_Code,'')
			OR  isnull(T.t9_code,'')							<> isnull(S.T9_code,'')
			OR  isnull(T.InsurerCode,'')						<> isnull(S.InsurerCode,'')
			OR  isnull(T.RPT_OFC_NM,'')							<> isnull(S.RPT_OFF_NAME,'')


			OR	isnull(T.solvency_II_regulatory_key,0)			<> isnull(S.solvency_II_regulatory_key,0)	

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


			OR  isnull(T.[CLMS_PROCSS_CLM_DEPT],'')				<> isnull(S.[CLMS_PROCSS_CLM_DEPT] ,'')	
		--	OR  isnull(T.[TIRS_UW_ASSM_CEDED_NAME],'')			<> isnull(S.[TIRS_UW_ASSM_CEDED_NAME],'')	
			OR  isnull(T.Claim_NBR,'')							<> isnull(S.Claim_NBR ,'')	
			OR  isnull(T.[CAT_KEY],'')							<> isnull(S.[CAT_KEY] ,'')	
			OR  isnull(T.[CatCode],'')							<> isnull(S.[CatCode] ,'')	 
			OR  isnull(T.[Summable_LOSS_PAID],0)				<> isnull(S.[Summable_LOSS_PAID],0) 
			OR  isnull(T.[SUMMABLE_LOSS_PAID_USD],0)			<> isnull(S.[SUMMABLE_LOSS_PAID_USD] ,0)  
			OR  isnull(T.[SUMMABLE_LAE],0) 						<> isnull(S.[SUMMABLE_LAE],0)
			OR  isnull(T.[SUMMABLE_LAE_USD],0)					<> isnull(S.[SUMMABLE_LAE_USD],0) 
			OR  isnull(T.[SUMMABLE_OS_LOSS],0)					<> isnull(S.[SUMMABLE_OS_LOSS] ,0)
			OR  isnull(T.[SUMMABLE_OS_LOSS_EXP],0)				<> isnull(S.[SUMMABLE_OS_LOSS_EXP],0) 
			OR  isnull(T.[SUMMABLE_OS_LOSS_USD],0) 				<> isnull(S.[SUMMABLE_OS_LOSS_USD],0)
			OR  isnull(T.[SUMMABLE_OS_LOSS_EXP_USD],0) 			<> isnull(S.[SUMMABLE_OS_LOSS_EXP_USD],0)
			OR  isnull(T.[Summable_Ceded_LOSS_PAID],0) 			<> isnull(S.[Summable_Ceded_LOSS_PAID],0) 
			OR  isnull(T.[SUMMABLE_Ceded_LOSS_PAID_USD],0)		<> isnull(S.[SUMMABLE_Ceded_LOSS_PAID_USD],0)  
			OR  isnull(T.[SUMMABLE_Ceded_LAE],0)  				<> isnull(S.[SUMMABLE_Ceded_LAE],0)
			OR  isnull(T.[SUMMABLE_Ceded_LAE_USD],0)  			<> isnull(S.[SUMMABLE_Ceded_LAE_USD],0)	
			OR  isnull(T.[SUMMABLE_Ceded_OS_LOSS],0)  			<> isnull(S.[SUMMABLE_Ceded_OS_LOSS],0)
			OR  isnull(T.[SUMMABLE_Ceded_OS_LOSS_EXP],0)	 	<> isnull(S.[SUMMABLE_Ceded_OS_LOSS_EXP],0) 
			OR  isnull(T.[SUMMABLE_Ceded_OS_LOSS_USD],0)		<> isnull(S.[SUMMABLE_Ceded_OS_LOSS_USD],0)
			OR  isnull(T.[SUMMABLE_Ceded_OS_LOSS_EXP_USD],0)	<> isnull(S.[SUMMABLE_Ceded_OS_LOSS_EXP_USD],0)
		)
		THEN 
		UPDATE  SET 
				 T.[aslob]							= case when  S.reg_Date = @CURRENT_REG_DATE then S.[aslob]								else T.[aslob] end
				,T.ceded_contract_NBR				= case when  S.reg_Date = @CURRENT_REG_DATE then S.ceded_contract_NBR					else T.ceded_contract_NBR end		
				,T.Financial_LOB					= case when  S.reg_Date = @CURRENT_REG_DATE then S.Financial_LOB						else T.Financial_LOB end

				--If no cat code or current month change accidentyear else do not
				,T.AccidentYear						= case when  S.reg_Date = @CURRENT_REG_DATE
																OR
																 S.CatCode =   ''				then S.AccidentYear							else T.AccidentYear end

				,T.t7_code							= case when  S.reg_Date = @CURRENT_REG_DATE then S.t7_code								else T.t7_code end	
				,T.t8_code							= case when  S.reg_Date = @CURRENT_REG_DATE then S.t8_code								else T.t8_code end
				,T.t9_code							= case when  S.reg_Date = @CURRENT_REG_DATE then S.t9_code								else T.t9_code end
				,T.InsurerCode						= case when  S.reg_Date = @CURRENT_REG_DATE then S.InsurerCode							else T.InsurerCode END
                
				--,T.RPT_OFC_NM						= case when  S.reg_Date = @CURRENT_REG_DATE then S.RPT_OFF_NAME							else T.RPT_OFC_NM end
			
				--,T.[MBU]							= case when  S.reg_Date = @CURRENT_REG_DATE then S.[MBU]								else T.[MBU] end				
				--,T.[L01]							= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L01]								else T.[L01] end				
				--,T.[L02]							= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L02]								else T.[L02] end				
				--,T.[L03]							= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L03]								else T.[L03] end				
				--,T.[L04]							= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L04]								else T.[L04] end

				
				--,T.[L06]							= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L06]								else T.[L06] end				
				--,T.[L10]							= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L10]								else T.[L10] end				
				--,T.[GD1]							= case when  S.reg_Date = @CURRENT_REG_DATE then S.[GD1]								else T.[GD1] end				
				--,T.[RPTCURR1_CD]					= case when  S.reg_Date = @CURRENT_REG_DATE then S.[RPTCURR1_CD]						else T.[RPTCURR1_CD] end				
				--,T.[RPTCURR2_CD]					= case when  S.reg_Date = @CURRENT_REG_DATE then S.[RPTCURR2_CD]						else T.[RPTCURR2_CD] end				
					
				--,T.RPTCURR1							= case when  S.reg_Date = @CURRENT_REG_DATE then S.RPTCURR1								else T.RPTCURR1 end				
				--,T.RPTCURR2							= case when  S.reg_Date = @CURRENT_REG_DATE then S.RPTCURR2								else T.RPTCURR2 end							
		
		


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
		
		

				,T.solvency_II_regulatory_key		= S.solvency_II_regulatory_key								
				,T.[CLMS_PROCSS_CLM_DEPT]			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[CLMS_PROCSS_CLM_DEPT]				else T.[CLMS_PROCSS_CLM_DEPT] end
			--	,T.[TIRS_UW_ASSM_CEDED_NAME]		= case when  S.reg_Date = @CURRENT_REG_DATE then S.[TIRS_UW_ASSM_CEDED_NAME]			else T.[TIRS_UW_ASSM_CEDED_NAME] end	
				,T.Claim_NBR						= S.Claim_NBR
				,T.[CAT_KEY]						= case when  S.reg_Date = @CURRENT_REG_DATE 
																OR
																S.CatCode =   T.CatCode			THEN s.CAT_KEY								else T.[CAT_KEY] end
				,T.CatCode							= case when  S.reg_Date = @CURRENT_REG_DATE then S.CatCode 								else T.CatCode end	
				,T.[Summable_LOSS_PAID]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[Summable_LOSS_PAID] 				else T.[Summable_LOSS_PAID] end							 
				,T.[SUMMABLE_LOSS_PAID_USD]			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_LOSS_PAID_USD] 			else T.[SUMMABLE_LOSS_PAID_USD] end
				,T.[SUMMABLE_LAE] 					= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_LAE] 						else T.[SUMMABLE_LAE] end
				,T.[SUMMABLE_LAE_USD]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_LAE_USD] 					else T.[SUMMABLE_LAE_USD] end
				,T.[SUMMABLE_OS_LOSS]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_OS_LOSS] 					else T.[SUMMABLE_OS_LOSS] end
				,T.[SUMMABLE_OS_LOSS_EXP]			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_OS_LOSS_EXP] 				else T.[SUMMABLE_OS_LOSS_EXP] end
				,T.[SUMMABLE_OS_LOSS_USD] 			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_OS_LOSS_USD] 				else T.[SUMMABLE_OS_LOSS_USD] end
				,T.[SUMMABLE_OS_LOSS_EXP_USD] 		= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_OS_LOSS_EXP_USD] 			else T.[SUMMABLE_OS_LOSS_EXP_USD] end
				,T.[Summable_Ceded_LOSS_PAID] 		= case when  S.reg_Date = @CURRENT_REG_DATE then S.[Summable_Ceded_LOSS_PAID]  			else T.[Summable_Ceded_LOSS_PAID] end
				,T.[SUMMABLE_Ceded_LOSS_PAID_USD] 	= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_LOSS_PAID_USD]   	else T.[SUMMABLE_Ceded_LOSS_PAID_USD] end
				,T.[SUMMABLE_Ceded_LAE]  			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_LAE] 				else T.[SUMMABLE_Ceded_LAE] end 	
				,T.[SUMMABLE_Ceded_LAE_USD]  		= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_LAE_USD]	 			else T.[SUMMABLE_Ceded_LAE_USD] end
				,T.[SUMMABLE_Ceded_OS_LOSS]  		= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_OS_LOSS] 			else T.[SUMMABLE_Ceded_OS_LOSS]  end
				,T.[SUMMABLE_Ceded_OS_LOSS_EXP] 	= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_OS_LOSS_EXP] 		else T.[SUMMABLE_Ceded_OS_LOSS_EXP] end
				,T.[SUMMABLE_Ceded_OS_LOSS_USD]  	= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_OS_LOSS_USD] 		else T.[SUMMABLE_Ceded_OS_LOSS_USD] end
				,T.[SUMMABLE_Ceded_OS_LOSS_EXP_USD]	= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_OS_LOSS_EXP_USD] 	else T.[SUMMABLE_Ceded_OS_LOSS_EXP_USD] end
				,T.[MATCH_SOURCE_FLAG]				= case when  S.reg_Date = @CURRENT_REG_DATE then  1										else 0 end 
			
			---  Store all the values that changed and had reg dates in prior months.  These should be reviewed and the row should be deleted in the the case that the update is approved.	
				,T.[Unmatched_Fields]=
					  CASE WHEN isnull(T.[aslob],'')					<> isnull(S.[aslob],'')						THEN CHAR(13)+CHAR(10)+'aslob:' + isnull(T.aslob,'') + ' -> '  +  isnull(S.aslob,'')  ELSE '' END   
					+ CASE WHEN isnull(T.ceded_contract_NBR,'')			<> isnull(S.ceded_contract_NBR,'')			THEN CHAR(13)+CHAR(10)+'ceded_contract_NBR:' + isnull(T.ceded_contract_NBR,'') + ' -> '  +  isnull(S.ceded_contract_NBR,'')  ELSE '' END   
					+ CASE WHEN isnull(T.Financial_LOB,'')				<> isnull(S.Financial_LOB,'')				THEN CHAR(13)+CHAR(10)+'Financial_LOB:' + isnull(T.Financial_LOB,'') + ' -> '  +  isnull(S.Financial_LOB,'')  ELSE '' END   
					+ CASE WHEN isnull(T.t7_code,'')					<> isnull(S.t7_code,'')						THEN CHAR(13)+CHAR(10)+'t7_code:' + isnull(T.t7_code,'') + ' -> '  +  isnull(S.t7_code,'')    ELSE '' END   
					+ CASE WHEN isnull(T.t8_code,'')					<> isnull(S.T8_Code,'')						THEN CHAR(13)+CHAR(10)+'T8_Code:' + isnull(T.T8_Code,'') + ' -> '  +  isnull(S.T8_Code,'')    ELSE '' END   
					+ CASE WHEN isnull(T.t9_code,'')					<> isnull(S.T9_code,'')						THEN CHAR(13)+CHAR(10)+'T9_code:' + isnull(T.T9_code,'') + ' -> '  +  isnull(S.T9_code,'')  ELSE '' END   

					+ CASE WHEN isnull(T.insurercode,'')				<> isnull(S.insurercode,'')					THEN CHAR(13)+CHAR(10)+'InsurerCode:' + isnull(T.InsurerCode,'') + ' -> '  +  isnull(S.InsurerCode,'')  ELSE '' END   
					+ CASE WHEN isnull(T.RPT_OFC_NM,'')					<> isnull(S.RPT_OFF_NAME,'')				THEN CHAR(13)+CHAR(10)+'RPT_OFC_NM:' + isnull(T.RPT_OFC_NM,'') + ' -> '  +  isnull(S.RPT_OFF_NAME,'')  ELSE '' END   

			
					+ CASE WHEN isnull(T.AccidentYear,'')				<> isnull(S.AccidentYear,'')				THEN CHAR(13)+CHAR(10)+  'AccidentYear:' + isnull(T.AccidentYear,'') + ' -> '  +  isnull(S.AccidentYear,'') + ' ' ELSE '' END   

					+ CASE WHEN isnull(T.solvency_II_regulatory_key,0)	<> isnull(S.solvency_II_regulatory_key,0)	THEN CHAR(13)+CHAR(10)+'solvency_II_regulatory_key:' + isnull(cast (T.solvency_II_regulatory_key as varchar),'') + ' -> '  +  isnull(cast(S.solvency_II_regulatory_key as varchar),'')  ELSE '' END   
			
					+ CASE WHEN isnull(T.[MBU],'')						<> isnull(S.[MBU],'')						THEN CHAR(13)+CHAR(10)+'MBU:' + isnull(T.[MBU],'') + ' -> '  +  isnull(S.[MBU],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L01],'')						<> isnull(S.[L01],'')						THEN CHAR(13)+CHAR(10)+'L01:' + isnull(T.[L01],'') + ' -> '  +  isnull(S.[L01],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L02],'')						<> isnull(S.[L02],'')						THEN CHAR(13)+CHAR(10)+'L02:' + isnull(T.[L02],'') + ' -> '  +  isnull(S.[L02],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L03],'')						<> isnull(S.[L03],'')						THEN CHAR(13)+CHAR(10)+'L03:' + isnull(T.[L03],'') + ' -> '  +  isnull(S.[L03],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L04],'')						<> isnull(S.[L04],'')						THEN CHAR(13)+CHAR(10)+'L04:' + isnull(T.[L04],'') + ' -> '  +  isnull(S.[L04],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L06],'')						<> isnull(S.[L06],'')						THEN CHAR(13)+CHAR(10)+'L06:' + isnull(T.[L06],'') + ' -> '  +  isnull(S.[L06],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[L10],'')						<> isnull(S.[L10],'')						THEN CHAR(13)+CHAR(10)+'L10:' + isnull(T.[L10],'') + ' -> '  +  isnull(S.[L10],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[GD1],'')						<> isnull(S.[GD1],'')						THEN CHAR(13)+CHAR(10)+'GD1:' + isnull(T.[GD1],'') + ' -> '  +  isnull(S.[GD1],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[RPTCURR1_CD],'')				<> isnull(S.[RPTCURR1_CD],'')				THEN CHAR(13)+CHAR(10)+'RPTCURR1_CD:' + isnull(T.[RPTCURR1_CD],'') + ' -> '  +  isnull(S.[RPTCURR1_CD],'')  ELSE '' END   
					+ CASE WHEN isnull(T.[RPTCURR2_CD],'')				<> isnull(S.[RPTCURR2_CD],'')				THEN CHAR(13)+CHAR(10)+'RPTCURR2_CD:' + isnull(T.[RPTCURR2_CD],'') + ' -> '  +  isnull(S.[RPTCURR2_CD],'')  ELSE '' END   		
			
			
					+ CASE WHEN isnull(CAST(T.RPTCURR1  AS numeric(9,6)),0)						<> isnull(CAST(S.RPTCURR1  AS numeric(9,6)),0)	THEN CHAR(13)+CHAR(10)+'RPTCURR1:'  + convert(varchar, isnull(T.RPTCURR1,0), 1) +  ' -> '   +  convert(varchar, isnull(S.RPTCURR1,0), 1) ELSE '' END   
					+ CASE WHEN isnull(CAST(T.RPTCURR2  AS numeric(9,6)),0)						<> isnull(CAST(S.RPTCURR2  AS numeric(9,6)),0)	THEN CHAR(13)+CHAR(10)+'RPTCURR2:'  + convert(varchar, isnull(T.RPTCURR2,0), 1) +  ' -> '   +  convert(varchar, isnull(S.RPTCURR2,0), 1) ELSE '' END   

					
					+ CASE WHEN isnull(T.[CLMS_PROCSS_CLM_DEPT],'')		<> isnull(S.[CLMS_PROCSS_CLM_DEPT],'')		THEN CHAR(13)+CHAR(10)+'CLMS_PROCSS_CLM_DEPT:' + isnull(T.[CLMS_PROCSS_CLM_DEPT],'')		 + ' -> '	+  isnull(S.[CLMS_PROCSS_CLM_DEPT],'')  ELSE '' END   
					--+ CASE WHEN isnull(T.[TIRS_UW_ASSM_CEDED_NAME],'')	<> isnull(S.[TIRS_UW_ASSM_CEDED_NAME],'')	THEN CHAR(13)+CHAR(10)+'TIRS_UW_ASSM_CEDED_NAME:' + isnull(T.[TIRS_UW_ASSM_CEDED_NAME],'') + ' -> '	+  isnull(S.[TIRS_UW_ASSM_CEDED_NAME],'')  ELSE '' END   	
					
					+ CASE WHEN isnull(T.Claim_NBR,'')					<> isnull(S.Claim_NBR,'')					THEN CHAR(13)+CHAR(10)+'Claim_NBR:' + isnull(T.Claim_NBR,'')								 + ' -> '	+  isnull(S.Claim_NBR,'')  ELSE '' END   
	
					+ CASE WHEN isnull(T.CatCode,'')					<> isnull(S.CatCode,'')						THEN CHAR(13)+CHAR(10)+'CatCode:' + isnull(T.CatCode,'')								 + ' -> '	+  isnull(S.CatCode,'')  ELSE '' END   
					+ CASE WHEN isnull(T.CAT_KEY,'')					<> isnull(S.CAT_KEY,'')						THEN CHAR(13)+CHAR(10)+'CAT_KEY:' + isnull(T.CAT_KEY,'')								 + ' -> '	+  isnull(S.CAT_KEY,'')  ELSE '' END   


					+ CASE WHEN isnull(T.[Summable_LOSS_PAID],0)		<> isnull(S.[Summable_LOSS_PAID],0)			THEN CHAR(13)+CHAR(10)+'Summable_LOSS_PAID:' + convert(varchar, isnull(T.[Summable_LOSS_PAID],0), 1) + ' -> '  +  convert(varchar, isnull(S.[Summable_LOSS_PAID],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_LOSS_PAID_USD],0)	<> isnull(S.[SUMMABLE_LOSS_PAID_USD],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_LOSS_PAID_USD:' + convert(varchar, isnull(T.[SUMMABLE_LOSS_PAID_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_LOSS_PAID_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_LAE],0)				<> isnull(S.[SUMMABLE_LAE],0)				THEN CHAR(13)+CHAR(10)+'SUMMABLE_LAE:' + convert(varchar, isnull(T.SUMMABLE_LAE,0), 1) + ' -> '  +  convert(varchar, isnull(S.SUMMABLE_LAE,0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_LAE_USD],0)			<> isnull(S.[SUMMABLE_LAE_USD],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_LAE_USD:' + convert(varchar, isnull(T.[SUMMABLE_LAE_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_LAE_USD],0), 1) ELSE '' END   	
					+ CASE WHEN isnull(T.[SUMMABLE_OS_LOSS],0)			<> isnull(S.[SUMMABLE_OS_LOSS],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_OS_LOSS:' + convert(varchar, isnull(T.[SUMMABLE_OS_LOSS],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_OS_LOSS],0), 1)ELSE '' END  
					+ CASE WHEN isnull(T.[SUMMABLE_OS_LOSS_EXP],0)		<> isnull(S.[SUMMABLE_OS_LOSS_EXP],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_OS_LOSS_EXP:' + convert(varchar, isnull(T.[SUMMABLE_OS_LOSS_EXP],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_OS_LOSS_EXP],0), 1) ELSE '' END  
					+ CASE WHEN isnull(T.[SUMMABLE_OS_LOSS_USD],0)		<> isnull(S.[SUMMABLE_OS_LOSS_USD],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_OS_LOSS_USD:' + convert(varchar, isnull(T.[SUMMABLE_OS_LOSS_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_OS_LOSS_USD],0), 1) ELSE '' END  			 
					+ CASE WHEN isnull(T.[SUMMABLE_OS_LOSS_EXP_USD],0)	<> isnull(S.[SUMMABLE_OS_LOSS_EXP_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_OS_LOSS_EXP_USD:' + convert(varchar, isnull(T.[SUMMABLE_OS_LOSS_EXP_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_OS_LOSS_EXP_USD],0), 1) ELSE '' END   
					
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_LOSS_PAID],0)			<> isnull(S.[SUMMABLE_CEDED_LOSS_PAID],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_LOSS_PAID:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_LOSS_PAID],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_LOSS_PAID],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_LOSS_PAID_USD],0)		<> isnull(S.[SUMMABLE_CEDED_LOSS_PAID_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_LOSS_PAID_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_LOSS_PAID_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_LOSS_PAID_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_LAE],0)				<> isnull(S.[SUMMABLE_CEDED_LAE],0)				THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_LAE:' + convert(varchar, isnull(T.SUMMABLE_CEDED_LAE,0), 1) + ' -> '  +  convert(varchar, isnull(S.SUMMABLE_CEDED_LAE,0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_LAE_USD],0)			<> isnull(S.[SUMMABLE_CEDED_LAE_USD],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_LAE_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_LAE_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_LAE_USD],0), 1) ELSE '' END   	
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_OS_LOSS],0)			<> isnull(S.[SUMMABLE_CEDED_OS_LOSS],0)			THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_OS_LOSS:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_OS_LOSS],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_OS_LOSS],0), 1) ELSE '' END  
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_OS_LOSS_EXP],0)		<> isnull(S.[SUMMABLE_CEDED_OS_LOSS_EXP],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_OS_LOSS_EXP:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_OS_LOSS_EXP],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_OS_LOSS_EXP],0), 1) ELSE '' END  
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_OS_LOSS_USD],0)		<> isnull(S.[SUMMABLE_CEDED_OS_LOSS_USD],0)		THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_OS_LOSS_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_OS_LOSS_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_OS_LOSS_USD],0), 1) ELSE '' END  			 
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_OS_LOSS_EXP_USD],0)	<> isnull(S.[SUMMABLE_CEDED_OS_LOSS_EXP_USD],0)	THEN CHAR(13)+CHAR(10)+'SUMMABLE_CEDED_OS_LOSS_EXP_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_OS_LOSS_EXP_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_OS_LOSS_EXP_USD],0), 1) ELSE '' END   
							
		
		when NOT MATCHED BY SOURCE
		THEN 	UPDATE  SET T.[MATCH_SOURCE_FLAG]	=0,
							T.[Unmatched_Fields]	= 'Row no longer exists in source'	
		WHEN NOT MATCHED BY TARGET 
		THEN INSERT (  [TREATY_NBR] ,  [UNDERWRITING_YEAR] ,	  ceded_contract_NBR	,  [CONTRACT_NBR] ,  [TIRS_ORIG_CURR_CD] ,  [TIRS_ORIG_CURR_NAME] ,  [lob_name] ,  [AccidentYear] ,   [aslob]  ,  [Financial_lOB],  [t7_code],  [t8_code], [InsurerCode],   RPT_OFC_NM   ,    [T9_code],  [CLMS_PROCSS_CLM_DEPT] ,  [TIRS_UW_ASSM_CEDED_NAME] ,  [reg_date] ,  Claim_NBR   ,   CatCode,   [TIRS_CLM_CD] ,   [CAT_KEY] ,  [Summable_LOSS_PAID] ,  [SUMMABLE_LOSS_PAID_USD]   ,[SUMMABLE_LAE] ,[SUMMABLE_LAE_USD] , [SUMMABLE_OS_LOSS] ,[SUMMABLE_OS_LOSS_EXP] ,[SUMMABLE_OS_LOSS_USD] ,[SUMMABLE_OS_LOSS_EXP_USD] ,[Summable_Ceded_LOSS_PAID] ,[SUMMABLE_Ceded_LOSS_PAID_USD]  ,[SUMMABLE_Ceded_LAE] ,[SUMMABLE_Ceded_LAE_USD] ,[SUMMABLE_Ceded_OS_LOSS] ,[SUMMABLE_Ceded_OS_LOSS_EXP] ,[SUMMABLE_Ceded_OS_LOSS_USD] ,[SUMMABLE_Ceded_OS_LOSS_EXP_USD],[Source] ,MATCH_SOURCE_FLAG,[unmatched_fields],solvency_II_regulatory_key )
			 VALUES (S.[TREATY_NBR] ,S.[UNDERWRITING_YEAR] ,	S.ceded_contract_NBR	,S.[CONTRACT_NBR] ,S.[TIRS_ORIG_CURR_CD] ,S.[TIRS_ORIG_CURR_NAME] ,S.[lob_name] ,S.[AccidentYear] , S.[aslob]  ,S.[Financial_lOB],S.[T7_Code],S.[T8_Code], S.Insurercode, S.RPT_OFF_NAME ,	S.[T9_code],S.[CLMS_PROCSS_CLM_DEPT] ,S.[TIRS_UW_ASSM_CEDED_NAME] ,S.[reg_date] ,S.Claim_NBR   , S.CatCode, S.[TIRS_CLM_CD] , S.[CAT_KEY] ,S.[Summable_LOSS_PAID] ,S.[SUMMABLE_LOSS_PAID_USD] ,S.[SUMMABLE_LAE] ,S.[SUMMABLE_LAE_USD] ,S.[SUMMABLE_OS_LOSS] ,S.[SUMMABLE_OS_LOSS_EXP] ,S.[SUMMABLE_OS_LOSS_USD] ,S.[SUMMABLE_OS_LOSS_EXP_USD] ,S.[Summable_Ceded_LOSS_PAID] ,S.[SUMMABLE_Ceded_LOSS_PAID_USD] ,S.[SUMMABLE_Ceded_LAE] ,S.[SUMMABLE_Ceded_LAE_USD],S.[SUMMABLE_Ceded_OS_LOSS] ,S.[SUMMABLE_Ceded_OS_LOSS_EXP] ,S.[SUMMABLE_Ceded_OS_LOSS_USD] ,S.[SUMMABLE_Ceded_OS_LOSS_EXP_USD],'TIRS',1,'',solvency_II_regulatory_key ) ;
	
	DROP TABLE #CLM_LOAD;
	DROP TABLE #accounting_periods;
	DROP TABLE #CLM_LOSS_PAID_OSLR;
	DROP TABLE #L04_data;


	EXEC ETL.support.send_alert @ps_alert_name = 'RS tirs unmatched fields'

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

