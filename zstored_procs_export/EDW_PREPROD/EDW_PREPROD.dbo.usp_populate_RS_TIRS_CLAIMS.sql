-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_populate_RS_TIRS_CLAIMS




CREATE   PROCEDURE dbo.usp_populate_RS_TIRS_CLAIMS
@FULL_LOAD bit = 0  -- false default value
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
	**      04/04/2018  Sekhar Mandava  
	**		2022-06-13	Max Hill		Add funds released - for intial run these have been set to update historic records but this should be reverted to only current month similar to all other measures
	**		2022-07-12	Max Hill		Add reinstatement premium - for intial run these have been set to update historic records but this should be reverted to only current month similar to all other measures
  **		2022-11-17	Robert Mc Gonigle  Added 'DISTINCT' to #CLM_LOAD to avoid duplicate key error. SD-215590, CCB-7899.
	**		2024-05-10	Ben Renshaw		Added InceptionFrom and InceptionTo to the dbo.solvency_II_regulatory_etl table to allow Solvency II mapping by inception date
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
		
		--DECLARE @FULL_LOAD bit = 0  -- false default value
		SELECT P2.accounting_period_date as reg_date, CAST(ISNULL(P1.accounting_period_close_date+1,'')AS DATE) Accounting_Start_Date,CAST( P2.accounting_period_close_date AS DATE) as Accounting_End_Date 
		into #accounting_periods FROM Insight.dbo.accounting_periods P2 left join
		Insight.dbo.accounting_periods P1 on P2.accounting_period_key =P1.accounting_period_key+1 ;
	
		--CREATE UNIQUE clustered INDEX PIndex
		--ON #accounting_periods ( reg_date, Accounting_Start_Date,Accounting_End_Date);

		CREATE COLUMNSTORE INDEX Pindex
		ON #accounting_periods ( reg_date, Accounting_Start_Date,Accounting_End_Date);

		DECLARE @CURRENT_REG_DATE DATETIME;

		SELECT @CURRENT_REG_DATE=   reg_date
		FROM  #accounting_periods P 
		where DATEADD(dd, DATEDIFF(dd, 0,getdate()), 0) between   
		DATEADD(dd, DATEDIFF(dd, 0,Accounting_Start_Date), 0)+1 and 	DATEADD(dd, DATEDIFF(dd, 0,Accounting_End_Date), 0)+1

			
		SELECT * INTO #CLAIM_TRANS FROM src_tirs_db.dbo.claim_trans 

		CREATE UNIQUE clustered INDEX PIndex
		ON #CLAIM_TRANS (trans_key);


		SELECT *  INTO #acct_doc FROM SRC_TIRS_DB.dbo.acct_doc
		CREATE clustered INDEX PIndex
		ON #acct_doc (doc_key);

		CREATE NONCLUSTERED  INDEX  PNCIndex
		ON #acct_doc (reg_dt);

		
		CREATE NONCLUSTERED  INDEX  PTRTIndex
		ON #acct_doc (trty_no,und_yr);

		SELECT DISTINCT tm2.trty_no,tm2.und_yr
		INTO #CLM_HIST
		FROM src_tirs_db.dbo.claim
		inner JOIN #CLAIM_TRANS ct ON ct.clm_key = claim.clm_key
		LEFT OUTER JOIN src_tirs_db.dbo.trty_master tm2 on tm2.trty_key = claim.trty_key
		WHERE ( ct.reg_dt >=@CURRENT_REG_DATE OR CT.touch_dt > DATEADD(DAY,-7,GETDATE())   
			OR EXISTS (SELECT 1 FROM EDW_PREPROD..TIRS_CATCODE_HISTORY TCH WHERE TCH.TIRS_CLM_CD=CT.trans_key AND  TCH.START_DATE > DATEADD(DAY,-45,GETDATE()))
		)

			CREATE CLUSTERED INDEX    PIndex
		ON #CLM_HIST ( trty_no,und_yr);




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
				--RTRIM(LTRIM(cast (ad.und_yr as varchar(4))))							COLLATE Latin1_General_CI_AI	as AccidentYear, 
				RTRIM(LTRIM(cast (AY.accidentyear AS varchar(4))))						COLLATE Latin1_General_CI_AI	as AccidentYear, 
				cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime)					as reg_date,
				RTRIM(LTRIM( AM.ASLOB))													COLLATE Latin1_General_CI_AI	AS ASLOB,
				--RTRIM(LTRIM(tm.clm_rpt_flg))											COLLATE Latin1_General_CI_AI	as CLMS_PROCSS_CLM_DEPT,
				--CASE tm.assumed_ceded_flg when 'C' then 'Ceded' when 'A' then 'Assumed' end COLLATE Latin1_General_CI_AI  as TIRS_UW_ASSM_CEDED_NAME,
				ad.assumed_ceded_flg													COLLATE Latin1_General_CI_AI	as assumed_ceded_flg,
				solvency_II_regulatory_key
				FROM  				
				src_tirs_db.dbo.acct_byline ab
				inner join #acct_doc ad on ab.doc_key = ad.doc_key
            				
					--left outer join SRC_TIRS_DB.dbo.xrf_doc_type DC on AD.doc_type_cd=DC.doc_type_cd
				left outer join SRC_TIRS_DB.dbo.trty_master tm on tm.trty_key = ad.trty_key
				LEFT JOIN 
					(
						SELECT DISTINCT Contract_NBR, YEAR(Reg_Date) AS accidentyear 
						FROM EDW_PREPROD.[dbo].[TIRS_Contract_Earning_Rates] WHERE Earning_Allocation_RT_PCT IS NOT NULL
					) AY ON AY.Contract_NBR=RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4)))) COLLATE Latin1_General_CI_AI	
						AND AY.accidentyear <= YEAR(cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime))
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
				AND
					(
								 
									EXISTS  
										(
											SELECT 1 FROM 
											src_tirs_db.dbo.acct_byline ab2
											inner join #acct_doc ad2 on ab2.doc_key = ad2.doc_key
											where	  
												  (ab2.touch_dt > DATEADD(DAY,-7,GETDATE()) OR ad2.touch_dt > DATEADD(DAY,-7,GETDATE()) OR ad2.create_dt  > DATEADD(DAY,-7,GETDATE())  OR  AD2.reg_dt >=@CURRENT_REG_DATE )
												  AND ad2.trty_no= ad.trty_no
												  AND ad2.und_yr=AD.und_yr	
										  )
								  OR 
									   EXISTS  (						   
										SELECT 1 FROM EDW_PREPROD..T_Code_History H 
										WHERE h.START_DATE > DATEADD(DAY,-45,GETDATE()) 
										AND RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI = H.Contract_NBR
										 ) -- get only contracts with L code changes in the last 45 days							
								OR 
									EXISTS(	
												SELECT 1 
												FROM
												#CLM_HIST tm2
												where tm2.trty_NO=ad.trty_no
												AND TM2.und_yr=ad.und_yr
												)
									
						OR
								@FULL_LOAD=1  -- load everything

					)
				)			
		SELECT   cte.TREATY_NBR, cte.UNDERWRITING_YEAR , cte.CONTRACT_NBR,  cte.CEDED_CONTRACT_NBR  , cte.TIRS_ORIG_CURR_CD, cte.TIRS_ORIG_CURR_NAME , solvency_II_regulatory_key,
		cte.lob_name,AccidentYear, aslob, /*CLMS_PROCSS_CLM_DEPT,*/assumed_ceded_flg,reg_date --MissingSeqID as reg_date  
		into #base_key
		FROM CTE

		
		CREATE clustered INDEX PIndex
		ON #base_key (CONTRACT_NBR);
		--OPTION (MAXRECURSION 0) ;

		SELECT * into #OS_LOSS_Prep FROM (
			SELECT 
			RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI	as CONTRACT_NBR,
			RTRIM(LTRIM(ad.curr_cd))												COLLATE Latin1_General_CI_AI	as TIRS_ORIG_CURR_CD,
			RTRIM(LTRIM(lob.desc_txt))												COLLATE Latin1_General_CI_AI	as LOB_NAME,
			--RTRIM(LTRIM(cast (ad.und_yr as varchar(4))))							COLLATE Latin1_General_CI_AI    as AccidentYear, 
			cast (acct_to_dt as datetime)																			as acct_to_dt,
			cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime)					as reg_date, 
			isnull(ab.os_losses,0)																					as OS_LOSS,
			isnull(ab.os_lae,0)																						as os_loss_exp,
			ad.assumed_ceded_flg													COLLATE Latin1_General_CI_AI	as assumed_ceded_flg
			FROM  				
				src_tirs_db.dbo.acct_byline ab
				inner join #acct_doc ad on ab.doc_key = ad.doc_key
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
				AND EXISTS (SELECT 1 FROM #base_key BK WHERE BK.CONTRACT_NBR=RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI)
		 )
			a
		

 SELECT  p2.CONTRACT_NBR, p2.assumed_ceded_flg, p2.TIRS_ORIG_CURR_CD, p2.LOB_NAME, MIN(Reg_DATE) MIN_Reg_DATE INTO #find_missing FROM #OS_LOSS_Prep p2
 GROUP BY  p2.CONTRACT_NBR, p2.TIRS_ORIG_CURR_CD, p2.LOB_NAME,assumed_ceded_flg

 CREATE clustered INDEX PIndex
		ON #find_missing (CONTRACT_NBR,assumed_ceded_flg, TIRS_ORIG_CURR_CD,MIN_Reg_DATE)


 ;with distincttotal AS (

  SELECT  CONTRACT_NBR,assumed_ceded_flg, TIRS_ORIG_CURR_CD, acct_to_dt, MIN(reg_date) MIN_acct_to_Reg_DATE  FROM #OS_LOSS_Prep  
  GROUP BY CONTRACT_NBR,assumed_ceded_flg, TIRS_ORIG_CURR_CD, acct_to_dt
 )

 INSERT INTO #OS_LOSS_Prep ( CONTRACT_NBR,	TIRS_ORIG_CURR_CD,	LOB_NAME,	acct_to_dt,	reg_date,	OS_LOSS,	os_loss_exp,	assumed_ceded_flg) 


 SELECT M.CONTRACT_NBR, M.TIRS_ORIG_CURR_CD,M.LOB_NAME, D.acct_to_dt,MIN_acct_to_Reg_DATE,0,0,M.assumed_ceded_flg FROM #find_missing M
 LEFT JOIN distincttotal D ON M.CONTRACT_NBR=D.CONTRACT_NBR
 AND M.assumed_ceded_flg=D.assumed_ceded_flg
 AND M.TIRS_ORIG_CURR_CD=D.TIRS_ORIG_CURR_CD
  WHERE 1=1
--and M.CONTRACT_NBR='105032004' problem policy
AND D.acct_to_dt >=m.MIN_Reg_DATE
AND NOT EXISTS ( SELECT 1 FROM #OS_LOSS_Prep O WHERE o.CONTRACT_NBR=M.CONTRACT_NBR AND O.TIRS_ORIG_CURR_CD=M.TIRS_ORIG_CURR_CD AND O.LOB_NAME=M.LOB_NAME AND O.acct_to_dt=D.acct_to_dt AND O.reg_date >= M.MIN_Reg_DATE) -- check that its greater than the min reg date
AND EXISTS (SELECT 1 FROM #OS_LOSS_Prep O2 WHERE o2.CONTRACT_NBR=M.CONTRACT_NBR AND o2.assumed_ceded_flg=M.assumed_ceded_flg AND o2.TIRS_ORIG_CURR_CD=M.TIRS_ORIG_CURR_CD AND o2.LOB_NAME=M.LOB_NAME AND (o2.OS_LOSS <> 0 OR o2.os_loss_exp <> 0)  )--check that at least one row for this lob name has had a balance 

CREATE clustered INDEX PIndex
		ON #OS_LOSS_Prep (CONTRACT_NBR,assumed_ceded_flg, TIRS_ORIG_CURR_CD,acct_to_dt,LOB_NAME,/*AccidentYear,*/reg_date);


INSERT INTO #base_key
        ( Treaty_NBR,UNDERWRITING_YEAR,CONTRACT_NBR,CEDED_CONTRACT_NBR,TIRS_ORIG_CURR_CD,TIRS_ORIG_CURR_NAME, solvency_II_regulatory_key, LOB_NAME, AccidentYear, ASLOB,assumed_ceded_flg, reg_date  )

SELECT DISTINCT  b2.Treaty_NBR,b2.UNDERWRITING_YEAR,b2.CONTRACT_NBR,b2.CEDED_CONTRACT_NBR,b2.TIRS_ORIG_CURR_CD,b2.TIRS_ORIG_CURR_NAME
, b2.solvency_II_regulatory_key, b2.LOB_NAME, b2.AccidentYear, b2.ASLOB,b2.assumed_ceded_flg, p.reg_date 
FROM #OS_LOSS_Prep P 
OUTER APPLY 
(SELECT DISTINCT b2.Treaty_NBR,b2.UNDERWRITING_YEAR,b2.CONTRACT_NBR,b2.CEDED_CONTRACT_NBR,b2.TIRS_ORIG_CURR_CD,b2.TIRS_ORIG_CURR_NAME, b2.solvency_II_regulatory_key
, b2.LOB_NAME, b2.AccidentYear, b2.ASLOB,b2.assumed_ceded_flg 
FROM #base_key B2 WHERE P.CONTRACT_NBR=b2.CONTRACT_NBR
 AND P.TIRS_ORIG_CURR_CD=B2.TIRS_ORIG_CURR_CD AND P.LOB_NAME=B2.LOB_NAME AND P.assumed_ceded_flg=B2.assumed_ceded_flg) b2
WHERE 1=1
AND NOT EXISTS (SELECT 1 FROM  #base_key B WHERE b.assumed_ceded_flg=p.assumed_ceded_flg 
AND b.CONTRACT_NBR=P.CONTRACT_NBR AND B.TIRS_ORIG_CURR_CD=P.TIRS_ORIG_CURR_CD AND B.LOB_NAME=P.LOB_NAME AND B.reg_date=P.reg_date);

		DROP INDEX PIndex ON #base_key;

	CREATE UNIQUE clustered INDEX PIndex
		ON #base_key (CONTRACT_NBR,  CEDED_CONTRACT_NBR  , TIRS_ORIG_CURR_CD, TIRS_ORIG_CURR_NAME , solvency_II_regulatory_key,
		lob_name,AccidentYear, aslob, assumed_ceded_flg,reg_date )


		--;WITH a AS (
		SELECT CONTRACT_NBR, assumed_ceded_flg, TIRS_ORIG_CURR_CD,LOB_NAME,acct_to_dt,reg_date
		,MAX(acct_to_dt) OVER(PARTITION BY CONTRACT_NBR, assumed_ceded_flg, TIRS_ORIG_CURR_CD ORDER BY reg_date) AS max_acct_to_dt
		,SUM(os_loss) OVER (PARTITION BY CONTRACT_NBR, assumed_ceded_flg, TIRS_ORIG_CURR_CD, acct_to_dt, LOB_NAME ORDER BY reg_date  ) os_loss
		,SUM(os_loss_exp) OVER (PARTITION BY CONTRACT_NBR,assumed_ceded_flg, TIRS_ORIG_CURR_CD, acct_to_dt, LOB_NAME ORDER BY reg_date  ) os_loss_exp
		INTO #OS_LOSS_Prep2
		FROM #OS_LOSS_Prep 
		--WHERE CONTRACT_NBR='105032004' 
	--	)

		
		CREATE clustered INDEX PIndex
		ON #OS_LOSS_Prep2 (CONTRACT_NBR,assumed_ceded_flg, TIRS_ORIG_CURR_CD,LOB_NAME,acct_to_dt,reg_date)


		;with b AS (
		SELECT CONTRACT_NBR, assumed_ceded_flg, TIRS_ORIG_CURR_CD,LOB_NAME,reg_date, a.os_loss-ISNULL(a.os_loss_lag,0) os_loss,  a.os_loss_exp-ISNULL(a.os_loss_exp_lag,0)  os_loss_exp 
		FROM (
				SELECT  CONTRACT_NBR, assumed_ceded_flg, TIRS_ORIG_CURR_CD,LOB_NAME,reg_date,a.os_loss, a.os_loss_exp
				, LAG(a.os_loss) OVER(PARTITION BY a.CONTRACT_NBR,assumed_ceded_flg,a.TIRS_ORIG_CURR_CD,a.LOB_NAME ORDER BY a.reg_date) os_loss_lag
				, LAG(a.os_loss_exp) OVER(PARTITION BY a.CONTRACT_NBR,assumed_ceded_flg,a.TIRS_ORIG_CURR_CD,a.LOB_NAME ORDER BY a.reg_date) os_loss_exp_lag
				FROM #OS_LOSS_Prep2 a WHERE a.acct_to_dt >= a.max_acct_to_dt
				--and CONTRACT_NBR='105032004' 
			) a
		)

		SELECT  
		ROW_NUMBER() OVER (ORDER BY b.CONTRACT_NBR) AS ID
		,B.CONTRACT_NBR 
		,b.assumed_ceded_flg
		,b.reg_date
		,B.TIRS_ORIG_CURR_CD
		,B.LOB_NAME 
		,  SUM(ISNULL(os_loss,0)) SUMMABLE_OS_LOSS, SUM(ISNULL(os_loss_exp,0)) SUMMABLE_OS_LOSS_EXP
		INTO #OS_LOSS
		FROM b 
		--right JOIN (SELECT DISTINCT CONTRACT_NBR,assumed_ceded_flg,reg_date, TIRS_ORIG_CURR_CD,LOB_NAME FROM  #base_key) BK ON B.CONTRACT_NBR=BK.CONTRACT_NBR AND B.assumed_ceded_flg=BK.assumed_ceded_flg AND B.TIRS_ORIG_CURR_CD=BK.TIRS_ORIG_CURR_CD AND B.LOB_NAME=BK.LOB_NAME AND B.reg_date=BK.reg_date
		GROUP BY B.CONTRACT_NBR 
		,b.assumed_ceded_flg
		,b.reg_date
		,B.TIRS_ORIG_CURR_CD
		,B.LOB_NAME 

	

		CREATE clustered INDEX PIndex
		ON #OS_LOSS (CONTRACT_NBR, TIRS_ORIG_CURR_CD,LOB_NAME, reg_date)



		SELECT CONTRACT_NBR,  assumed_ceded_flg,TIRS_ORIG_CURR_CD,LOB_NAME,reg_date, accidentyear
		,SUM(SUMMABLE_OS_LOSS) AS SUMMABLE_OS_LOSS
		,SUM(SUMMABLE_OS_LOSS_EXP) AS SUMMABLE_OS_LOSS_EXP
		,SUM(SUMMABLE_OS_LOSS * xt.xch_rt) AS SUMMABLE_OS_LOSS_USD
		,SUM(SUMMABLE_OS_LOSS_EXP * xt.xch_rt) AS SUMMABLE_OS_LOSS_EXP_USD
		INTO #OS_LOSS_AY
		FROM
		 (
				 SELECT C.CONTRACT_NBR,  C.assumed_ceded_flg, C.TIRS_ORIG_CURR_CD, C.LOB_NAME,C.reg_date, CAST(YEAR(t2.reg_date) AS VARCHAR(4)) COLLATE Latin1_General_CI_AI AS accidentyear
				 ,t2.reg_date AS t2reg_date
				 , t2.updatedalloc
				 ,t2.updatedalloc- ISNULL(LAG(t2.updatedalloc) OVER (PARTITION BY  C.ID ORDER BY T2.reg_date),0)  AS allocpercent
				 ,SUMMABLE_OS_LOSS AS unallocated_SUMMABLE_OS_LOSS
				 ,   SUMMABLE_OS_LOSS  * (t2.updatedalloc- ISNULL(LAG(t2.updatedalloc) OVER (PARTITION BY  C.ID ORDER BY T2.reg_date),0) )SUMMABLE_OS_LOSS 
				 ,   SUMMABLE_OS_LOSS_EXP  * (t2.updatedalloc- ISNULL(LAG(t2.updatedalloc) OVER (PARTITION BY  C.ID ORDER BY T2.reg_date),0) )SUMMABLE_OS_LOSS_EXP 
				 FROM #OS_LOSS C
				 OUTER  APPLY ( 
						SELECT TOP 1 * FROM (
							SELECT TOP 2 *,
							ISNULL(
							Earning_Allocation_RT_PCT
							 * 
							 1
							/
							LAG(T.Earning_Allocation_RT_PCT) OVER (PARTITION BY T.CONTRACT_NBR ORDER BY T.reg_date DESC
							) 
							,1) updatedalloc
				
							FROM EDW_PREPROD.[dbo].[TIRS_Contract_Earning_Rates] T 
							WHERE T.reg_DATE <=C.reg_date
							and T.CONTRACT_NBR=C.CONTRACT_NBR
							AND T.Earning_Allocation_RT_PCT IS NOT null
							ORDER BY T.reg_date DESC
							) a ORDER BY a.reg_date asc
						) T
				OUTER APPLY ( 
							SELECT  *,
							ISNULL(
							Earning_Allocation_RT_PCT
							 * 
							 T.updatedalloc
							/
							LAG(T.Earning_Allocation_RT_PCT) OVER (PARTITION BY T2.CONTRACT_NBR ORDER BY T2.reg_date DESC
							) 
							,1) updatedalloc
				
							FROM EDW_PREPROD.[dbo].[TIRS_Contract_Earning_Rates] T2 
							WHERE T2.reg_DATE <=C.reg_date
							and T2.CONTRACT_NBR=C.CONTRACT_NBR
							AND T2.Earning_Allocation_RT_PCT IS NOT null
						) T2
		) A
		LEFT outer join SRC_TIRS_DB.dbo.xrf_curr_cds AS xt ON a.TIRS_ORIG_CURR_CD = xt.curr_cd COLLATE DATABASE_DEFAULT AND a.reg_date = xt.xch_rt_dt
		GROUP BY CONTRACT_NBR,  assumed_ceded_flg,TIRS_ORIG_CURR_CD,LOB_NAME,reg_date, accidentyear


		CREATE clustered INDEX PIndex
		ON #OS_LOSS_AY (CONTRACT_NBR, TIRS_ORIG_CURR_CD,LOB_NAME,AccidentYear, reg_date)


		--;with ACCOUNTING_LOSS_PAID as (
 			SELECT  
			ROW_NUMBER() OVER(ORDER BY RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))) AS ID,
			RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI	as CONTRACT_NBR,
			AD.assumed_ceded_flg													COLLATE Latin1_General_CI_AI	as assumed_ceded_flg,
			RTRIM(LTRIM(ad.curr_cd))												COLLATE Latin1_General_CI_AI	as TIRS_ORIG_CURR_CD,
			RTRIM(LTRIM(lob.desc_txt))												COLLATE Latin1_General_CI_AI	as LOB_NAME,
			--RTRIM(LTRIM(cast (ad.und_yr as varchar(4))))							COLLATE Latin1_General_CI_AI	as AccidentYear,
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
			--SUM(isnull(no_clm_rebate,0)	)																			as SUMMABLE_NO_CLM_RBT,
			--SUM(isnull(no_clm_rebate * xt.xch_rt,0))																as SUMMABLE_NO_CLM_RBT_USD
			SUM(isnull(-AB.funds_rel_loss,0))																		as SUMMABLE_funds_released_losses,
			SUM(isnull(-AB.funds_rel_loss* xt.xch_rt,0))															as SUMMABLE_funds_released_losses_USD,
			SUM(isnull(case when dc.desc_txt = 'Reinstatement Premium' and ab.doc_no is not null then AB.prem_wr end,0))					as SUMMABLE_reinstatement_premium,
			SUM(isnull(case when dc.desc_txt = 'Reinstatement Premium' and ab.doc_no is not null then AB.prem_wr* xt.xch_rt end,0))			as SUMMABLE_reinstatement_premium_USD
			INTO #ACCOUNTING_LOSS_PAID
			FROM  				
			src_tirs_db.dbo.acct_byline ab
			inner join #acct_doc ad on ab.doc_key = ad.doc_key
			left outer join SRC_TIRS_DB.dbo.xrf_doc_type DC on AD.doc_type_cd=DC.doc_type_cd
			LEFT outer join SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = ab.pr_cls_cd
			LEFT outer join SRC_TIRS_DB.dbo.xrf_curr_cds AS xt ON ad.curr_cd = xt.curr_cd AND cast(isnull(ad.reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime) = xt.xch_rt_dt
			where ad.status_flg  = 'P'
			AND EXISTS (SELECT 1 FROM #base_key BK WHERE BK.CONTRACT_NBR=RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4))))COLLATE Latin1_General_CI_AI)
			group by 
			RTRIM(LTRIM(CAST (ad.trty_no as char(5)) + cast (ad.und_yr as char(4)))),
			AD.assumed_ceded_flg,
			RTRIM(LTRIM(ad.curr_cd)),
			RTRIM(LTRIM(lob.desc_txt)),
			RTRIM(LTRIM(cast (ad.und_yr as varchar(4)))),
			cast(isnull(reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) as datetime)
		--)

		CREATE clustered INDEX PIndex
		ON #ACCOUNTING_LOSS_PAID (CONTRACT_NBR, reg_date)
		

			SELECT CONTRACT_NBR,assumed_ceded_flg,TIRS_ORIG_CURR_CD ,LOB_NAME,reg_date,accidentyear
				,SUM(Summable_LOSS_PAID * allocpercent) AS Summable_LOSS_PAID
				,SUM(SUMMABLE_LOSS_PAID_USD * allocpercent) AS SUMMABLE_LOSS_PAID_USD
				,SUM(SUMMABLE_LOSS_EXP_PAID * allocpercent) AS SUMMABLE_LOSS_EXP_PAID
				,SUM(SUMMABLE_LOSS_EXP_PAID_USD* allocpercent) AS SUMMABLE_LOSS_EXP_PAID_USD
				,SUM(SUMMABLE_LAE* allocpercent) AS SUMMABLE_LAE
				,SUM(SUMMABLE_LAE_USD* allocpercent) AS SUMMABLE_LAE_USD
				,SUM(SUMMABLE_CASH_LOSS_ADV_AMT* allocpercent) AS SUMMABLE_CASH_LOSS_ADV_AMT
				,SUM(SUMMABLE_CASH_LOSS_ADV_AMT_USD* allocpercent) AS SUMMABLE_CASH_LOSS_ADV_AMT_USD
				,SUM(SUMMABLE_CASH_LOSS_REFUND* allocpercent) AS SUMMABLE_CASH_LOSS_REFUND
				,SUM(SUMMABLE_CASH_LOSS_REFUND_USD* allocpercent) AS SUMMABLE_CASH_LOSS_REFUND_USD
				--,SUM(SUMMABLE_NO_CLM_RBT* allocpercent) AS SUMMABLE_NO_CLM_RBT
				--,SUM(SUMMABLE_NO_CLM_RBT_USD* allocpercent) AS SUMMABLE_NO_CLM_RBT_USD
				,SUM(SUMMABLE_funds_released_losses* allocpercent) AS SUMMABLE_funds_released_losses
				,SUM(SUMMABLE_funds_released_losses_USD* allocpercent) AS SUMMABLE_funds_released_losses_USD
				,SUM(SUMMABLE_reinstatement_premium* allocpercent) AS SUMMABLE_reinstatement_premium
				,SUM(SUMMABLE_reinstatement_premium_USD* allocpercent) AS SUMMABLE_reinstatement_premium_USD				
				INTO #ACCOUNTING_LOSS_PAID_AY
			FROM 
				(
					SELECT C.CONTRACT_NBR, C.assumed_ceded_flg,C.TIRS_ORIG_CURR_CD,C.LOB_NAME,C.reg_date,CAST(YEAR(t2.reg_date) AS VARCHAR(4)) COLLATE Latin1_General_CI_AI AS accidentyear
					,Summable_LOSS_PAID	,SUMMABLE_LOSS_PAID_USD ,SUMMABLE_LOSS_EXP_PAID ,SUMMABLE_LOSS_EXP_PAID_USD	,SUMMABLE_LAE	,SUMMABLE_LAE_USD	,SUMMABLE_CASH_LOSS_ADV_AMT	,SUMMABLE_CASH_LOSS_ADV_AMT_USD	,SUMMABLE_CASH_LOSS_REFUND	,SUMMABLE_CASH_LOSS_REFUND_USD	--,SUMMABLE_NO_CLM_RBT,SUMMABLE_NO_CLM_RBT_USD
					,SUMMABLE_funds_released_losses,SUMMABLE_funds_released_losses_USD
					,SUMMABLE_reinstatement_premium,SUMMABLE_reinstatement_premium_USD
					,t2.updatedalloc
					,t2.updatedalloc- ISNULL(LAG(t2.updatedalloc) OVER (PARTITION BY  C.ID ORDER BY T2.reg_date),0)  AS allocpercent
					 FROM #ACCOUNTING_LOSS_PAID C
					 OUTER APPLY ( 
								SELECT TOP 1 * FROM (
									SELECT TOP 2 *,
									ISNULL(
									Earning_Allocation_RT_PCT
									 * 
									 1
									/
									LAG(T.Earning_Allocation_RT_PCT) OVER (PARTITION BY T.CONTRACT_NBR ORDER BY T.reg_date DESC
									) 
									,1) updatedalloc
				
									FROM EDW_PREPROD.[dbo].[TIRS_Contract_Earning_Rates] T WHERE T.reg_DATE <=C.reg_date
									and T.CONTRACT_NBR=C.CONTRACT_NBR
									AND T.Earning_Allocation_RT_PCT IS NOT null
									ORDER BY T.reg_date DESC
									) a ORDER BY a.reg_date asc
								) T
								OUTER APPLY ( 
									SELECT  *,
									ISNULL(
									Earning_Allocation_RT_PCT
									 * 
									 T.updatedalloc
									/
									LAG(T.Earning_Allocation_RT_PCT) OVER (PARTITION BY T2.CONTRACT_NBR ORDER BY T2.reg_date DESC
									) 
									,1) updatedalloc
				
									FROM EDW_PREPROD.[dbo].[TIRS_Contract_Earning_Rates] T2 WHERE T2.reg_DATE <=C.reg_date
									and T2.CONTRACT_NBR=C.CONTRACT_NBR
									AND T2.Earning_Allocation_RT_PCT IS NOT null
								) T2
					)a
					 GROUP BY  CONTRACT_NBR,assumed_ceded_flg,TIRS_ORIG_CURR_CD,LOB_NAME,reg_date,accidentyear
					
	
			CREATE clustered INDEX PIndex
			ON #ACCOUNTING_LOSS_PAID_AY ( CONTRACT_NBR ,LOB_NAME,AccidentYear,TIRS_ORIG_CURR_CD,reg_date ,assumed_ceded_flg)

		--,CLM_LOSS_PAID_OSLR as (
			SELECT 
			RTRIM(LTRIM(cast(tm.trty_no as varchar(5))))				COLLATE Latin1_General_CI_AI						as TREATY_NBR,
			RTRIM(LTRIM(cast (tm.und_yr as varchar(4))))				COLLATE Latin1_General_CI_AI						as UNDERWRITING_YEAR,
			RTRIM(LTRIM(CAST (tm.trty_no as char(5)) 
			+ cast (tm.und_yr as char(4))))								COLLATE Latin1_General_CI_AI						as CONTRACT_NBR,
			RTRIM(LTRIM(CAST (ceded_tm.trty_no as char(5)) + cast (ceded_tm.und_yr as char(4))))COLLATE Latin1_General_CI_AI	as CEDED_CONTRACT_NBR, 
			ISNULL(RTRIM(LTRIM(ct.curr_cd)),RTRIM(LTRIM(claim.curr_cd)))COLLATE Latin1_General_CI_AI						as TIRS_ORIG_CURR_CD,
			RTRIM(LTRIM(cn.curr_nm))									COLLATE Latin1_General_CI_AI						as TIRS_ORIG_CURR_NAME,
			RTRIM(LTRIM(lob.desc_txt))									COLLATE Latin1_General_CI_AI						as TIRS_LOB_NAME,
			IIF(tm.und_YR > YEAR(CLAIM.loss_Dt)
				,RTRIM(LTRIM(cast (tm.und_yr as varchar(4)))) COLLATE Latin1_General_CI_AI
				,CAST (YEAR(	cast(claim.loss_dt as datetime)) as varchar(4))	COLLATE Latin1_General_CI_AI						
			)																												AS AccidentYear,
			cast(claim.loss_dt as datetime)																					AS ClaimLossDate,			 
			cast(isnull(ct.reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, claim.create_dt), 0)) as datetime)					 	as REG_DATE,
			RTRIM(LTRIM(AM.ASLOB))										COLLATE Latin1_General_CI_AI						AS ASLOB,
		--	RTRIM(LTRIM(tm.clm_rpt_flg))								COLLATE Latin1_General_CI_AI						as CLMS_PROCSS_CLM_DEPT,
		-- 04/24/208 Geting assumed_ceded_flg	 from CLAIM_TRANS table insted of trty_master table due to issue with AND Claim_NBR ='62637'
			CT.assumed_ceded_flg	 									COLLATE Latin1_General_CI_AI						as assumed_ceded_flg,
			--TM.assumed_ceded_flg										COLLATE Latin1_General_CI_AI						as assumed_ceded_flg,
			--CASE tm.assumed_ceded_flg 
			--	when 'C' then 'Ceded' when 'A'
			--	then 'Assumed'
			--end															COLLATE Latin1_General_CI_AI						as TIRS_UW_ASSM_CEDED_NAME,
			ISNULL(CAST(CAT.cat_key as varchar(20)),'')					COLLATE Latin1_General_CI_AI						AS CAT_KEY,
			cast (isnull(CatCode.SunCatCode,'') as varchar(10))			COLLATE Latin1_General_CI_AI						as CatCode, 
			cast (isnull(ct.trans_key,'') as varchar(10))				COLLATE Latin1_General_CI_AI						as TIRS_CLM_CD, 
			cast (isnull(claim.clm_key,'') as varchar(10))				COLLATE Latin1_General_CI_AI						as Claim_NBR, 
			CAST(ISNULL(ct.trc_xpns,0)  + ISNULL(ct.indmnty_amt,0)	 AS MONEY)												as Summable_LOSS_PAID,
			CAST(ISNULL(ct.xpns_amt,0)	AS MONEY)																			as SUMMABLE_LAE, 
			CAST((ISNULL(ct.trc_xpns,0)  + ISNULL(ct.indmnty_amt,0)) * isnull(xt.xch_rt ,0)	AS MONEY)						as SUMMABLE_LOSS_PAID_USD,
			CAST(ISNULL(ct.xpns_amt   *   xt.xch_rt ,0)	AS MONEY)															as SUMMABLE_LAE_USD,
			CAST(ISNULL(ct.delta_ac_rsrvs,0)	  + ISNULL(ct.delta_rsrvs,0)	AS MONEY)									as Summable_OS_LOSS , 
			CAST(ISNULL(ct.delta_lae_rsrvs,0)	AS MONEY)																	as Summable_os_loss_exp, 
			CAST(ISNULL(ct.delta_ac_rsrvs* xt.xch_rt ,0)	 + ISNULL(ct.delta_rsrvs * xt.xch_rt ,0)	AS MONEY)			as Summable_OS_LOSS_USD , 
			CAST(ISNULL(ct.delta_lae_rsrvs* xt.xch_rt ,0)	AS MONEY)														as Summable_os_loss_exp_USD,
			CAST(ISNULL(ct.reinstmt_amt ,0)	AS MONEY)																		as SUMMABLE_reinstatement_premium,
			CAST(ISNULL(ct.reinstmt_amt* xt.xch_rt ,0)	AS MONEY)															as SUMMABLE_reinstatement_premium_USD,
			solII.solvency_II_regulatory_key,
			RTRIM(LTRIM(cc.desc_txt))																						AS claim_description,
			ROW_NUMBER() OVER (ORDER BY ct.trans_key)																		AS ID
			INTO #CLM_LOSS_PAID_OSLR 
			FROM src_tirs_db.dbo.claim
			inner JOIN #CLAIM_TRANS ct ON ct.clm_key = claim.clm_key
			LEFT OUTER JOIN src_tirs_db.dbo.trty_master tm on tm.trty_key = claim.trty_key
			left outer join SRC_TIRS_DB.dbo.trty_master ceded_tm on ceded_tm.trty_key = CT.Ceded_trty_key
			LEFT OUTER JOIN src_tirs_db.dbo.xrf_claim_type_cds cc ON claim.claim_type_cd = cc.claim_type_cd 
			LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_lob_cds lob on lob.lob_cd = claim.lob_key 
			LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_annl_stmt_line aslob on lob.annl_stmt_key = aslob.annl_stmt_key
			LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_curr_names cn ON ct.curr_cd = cn.curr_cd  
			LEFT OUTER JOIN SRC_TIRS_DB.dbo.claim_cat CAT on CAT.clm_key=claim.clm_key
			LEFT OUTER JOIN IBNR.dbo.CatCode_Mapping CatCode ON ISNULL(CAST(CAT.cat_key as varchar(20)),'')	 = CatCode.EDWCatCode collate DATABASE_DEFAULT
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
			--where RTRIM(LTRIM(cc.desc_txt))	 not in ('Informational Only', 'Sub Claim')  
			WHERE NOT 
			(CC.desc_txt in ('Informational Only', 'Sub Claim')   AND cast (YEAR(	cast(claim.loss_dt as datetime)) as varchar(4)) < RTRIM(LTRIM(cast (tm.und_yr as varchar(4)))))
			 AND EXISTS (SELECT 1 FROM #base_key BK WHERE BK.CONTRACT_NBR=RTRIM(LTRIM(CAST (TM.trty_no as char(5)) + cast (TM.und_yr as char(4))))COLLATE Latin1_General_CI_AI)

		--)

		
			CREATE clustered INDEX PIndex
			ON #CLM_LOSS_PAID_OSLR ( CONTRACT_NBR ,reg_date )

		SELECT * INTO #CLM_LOSS_PAID_OSLR_INFO FROM (
			SELECT  o.treaty_NBR,O.UNDERWRITING_YEAR,  O.CONTRACT_NBR,O.CEDED_CONTRACT_NBR,O.TIRS_ORIG_CURR_CD,O.TIRS_ORIG_CURR_NAME, O.TIRS_LOB_NAME,O.REG_DATE,O.ASLOB,O.assumed_ceded_flg
			,O.accidentyear
			,'' AS cat_key,'' AS catcode
			--,O.CAT_KEY,O.CatCode
			,O.TIRS_CLM_CD,O.Claim_NBR,o.solvency_II_regulatory_key, 'minus informational' AS adjustmenttype
				,CAST(-SUM(Summable_LOSS_PAID * allocpercent)AS MONEY) AS Summable_LOSS_PAID
				,CAST(-SUM(SUMMABLE_LOSS_PAID_USD * allocpercent)AS MONEY) AS SUMMABLE_LOSS_PAID_USD
				,CAST(-SUM(SUMMABLE_LAE* allocpercent)AS MONEY) AS SUMMABLE_LAE
				,CAST(-SUM(SUMMABLE_LAE_USD* allocpercent)AS MONEY) AS SUMMABLE_LAE_USD
				,CAST(-SUM(Summable_OS_LOSS* allocpercent)AS MONEY) AS Summable_OS_LOSS
				,CAST(-SUM(Summable_OS_LOSS_USD* allocpercent)AS MONEY) AS Summable_OS_LOSS_USD
				,CAST(-SUM(Summable_os_loss_exp * allocpercent)AS MONEY) AS Summable_os_loss_exp
				,CAST(-SUM(Summable_os_loss_exp_USD* allocpercent)AS MONEY) AS Summable_os_loss_exp_USD
				,CAST(-SUM(SUMMABLE_reinstatement_premium* allocpercent)AS MONEY) AS SUMMABLE_reinstatement_premium
				,CAST(-SUM(SUMMABLE_reinstatement_premium_USD* allocpercent)AS MONEY) AS SUMMABLE_reinstatement_premium_USD
			 FROM (
				SELECT o.treaty_NBR,O.UNDERWRITING_YEAR,  O.CONTRACT_NBR,O.CEDED_CONTRACT_NBR,O.TIRS_ORIG_CURR_CD,O.TIRS_ORIG_CURR_NAME,O.TIRS_LOB_NAME,O.REG_DATE,O.ASLOB,O.assumed_ceded_flg,O.CAT_KEY,O.CatCode,O.TIRS_CLM_CD,O.Claim_NBR,o.solvency_II_regulatory_key
				, CAST(YEAR(t2.reg_date) AS CHAR(4)) AS accidentyear
				,O.Summable_LOSS_PAID,o.SUMMABLE_LAE,o.SUMMABLE_LAE_USD, O.SUMMABLE_LOSS_PAID_USD,O.Summable_OS_LOSS,o.Summable_os_loss_exp,o.Summable_OS_LOSS_USD,o.Summable_os_loss_exp_USD, o.SUMMABLE_reinstatement_premium, o.SUMMABLE_reinstatement_premium_USD
						,t2.updatedalloc
						,t2.updatedalloc- ISNULL(LAG(t2.updatedalloc) OVER (PARTITION BY  o.ID ORDER BY T2.reg_date),0)  AS allocpercent
						  FROM  #CLM_LOSS_PAID_OSLR O
				 OUTER APPLY ( 
					SELECT TOP 1 * FROM (
						SELECT TOP 2 *,
						ISNULL(
						Earning_Allocation_RT_PCT
							* 
							1
						/
						LAG(T.Earning_Allocation_RT_PCT) OVER (PARTITION BY T.CONTRACT_NBR ORDER BY T.REG_DATE DESC) 
						,1) updatedalloc
				
						FROM EDW_PREPROD.[dbo].[TIRS_Contract_Earning_Rates] T WHERE T.reg_DATE <=O.REG_DATE
						and T.CONTRACT_NBR=o.CONTRACT_NBR
						AND T.Earning_Allocation_RT_PCT IS NOT null
						ORDER BY T.reg_date DESC
						) a ORDER BY a.reg_date asc
					) T
					OUTER APPLY ( 
						SELECT  *,
						ISNULL(
						Earning_Allocation_RT_PCT
							* 
							T.updatedalloc
						/
						LAG(T.Earning_Allocation_RT_PCT) OVER (PARTITION BY T2.CONTRACT_NBR ORDER BY T2.reg_date DESC
						) 
						,1) updatedalloc
				
						FROM EDW_PREPROD.[dbo].[TIRS_Contract_Earning_Rates] T2 WHERE T2.reg_DATE <=o.reg_date
						and T2.CONTRACT_NBR=o.CONTRACT_NBR
						AND T2.Earning_Allocation_RT_PCT IS NOT null
					) T2
				 WHERE o.claim_description IN ('Informational Only', 'Sub Claim')  
				)o
				GROUP BY  o.treaty_NBR,O.UNDERWRITING_YEAR,  O.CONTRACT_NBR,O.CEDED_CONTRACT_NBR,O.TIRS_ORIG_CURR_CD,O.TIRS_ORIG_CURR_NAME,O.TIRS_LOB_NAME,O.REG_DATE,O.ASLOB,O.assumed_ceded_flg
				--,O.CAT_KEY,O.CatCode
				,O.accidentyear
				,O.TIRS_CLM_CD,O.Claim_NBR,o.solvency_II_regulatory_key
		
			UNION all
			SELECT TREATY_NBR, UNDERWRITING_YEAR, CONTRACT_NBR,	CEDED_CONTRACT_NBR,	TIRS_ORIG_CURR_CD,	TIRS_ORIG_CURR_NAME,	TIRS_LOB_NAME,	REG_DATE,	ASLOB,	assumed_ceded_flg, AccidentYear,	CAT_KEY,	CatCode,	TIRS_CLM_CD,	Claim_NBR,	solvency_II_regulatory_key
			, 'plus informational' as	adjustmenttype,	Summable_LOSS_PAID,	SUMMABLE_LOSS_PAID_USD,	SUMMABLE_LAE,	SUMMABLE_LAE_USD,	Summable_OS_LOSS,	Summable_OS_LOSS_USD,	Summable_os_loss_exp,	Summable_os_loss_exp_USD, SUMMABLE_reinstatement_premium, SUMMABLE_reinstatement_premium_USD
			FROM #CLM_LOSS_PAID_OSLR
     		WHERE claim_description IN ('Informational Only', 'Sub Claim') 
			) A

		SELECT * INTO #LGC FROM  EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES

		CREATE clustered INDEX PIndex
		ON #LGC (ISOCode,JoinMonth)

		DROP TABLE IF EXISTS #LGCUnique

		SELECT ISOCode
			,JoinDate
			,ExchangeRate
		INTO #LGCUnique
		FROM (
			SELECT ISOCode
				,JoinDate = TRY_CAST(REPLACE(JoinMonth, '/', '-') + '-01' AS DATE)
				,ExchangeRate
				,InstanceNumber = ROW_NUMBER() OVER (PARTITION BY ISOCode, JoinMonth ORDER BY JoinMonth)
			FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
			WHERE JoinMonth IS NOT NULL
			) x
		WHERE InstanceNumber = 1

SELECT H.* INTO  #TIRS_CATCODE_HISTORY FROM edw_preprod..TIRS_CATCODE_HISTORY H
		--WHERE EXISTS (
		--	SELECT  cast (isnull(ct.trans_key,'') as varchar(10))	
		--	FROM #CLAIM_TRANS CT  
		--	INNER JOIN  SRC_TIRS_DB..claim ON ct.clm_key = claim.clm_key
		--	INNER JOIN src_tirs_db.dbo.trty_master tm on tm.trty_key = claim.trty_key
		--	INNER JOIN (SELECT DISTINCT CONTRACT_NBR FROM #base_key) BK ON BK.CONTRACT_NBR COLLATE Latin1_General_CI_AI = RTRIM(LTRIM(CAST (tm.trty_no as char(5))+ cast (tm.und_yr as char(4)))) 	COLLATE Latin1_General_CI_AI
		--	WHERE cast (isnull(ct.trans_key,'') as varchar(10))				COLLATE Latin1_General_CI_AI	= H.TIRS_CLM_CD
		--	)

	CREATE COLUMNSTORE INDEX Pindex
		ON #TIRS_CATCODE_HISTORY ( TIRS_CLM_CD,START_DATE,END_DATE);


		--DROP TABLE #CLM_LOAD
		;WITH CLM_LOAD AS (
		select 
		 BK.TREATY_NBR
		,BK.UNDERWRITING_YEAR 
		,BK.Ceded_CONTRACT_NBR
		,cast(BK.CONTRACT_NBR as varchar (25)) as CONTRACT_NBR
		,BK.TIRS_ORIG_CURR_CD
		,BK.TIRS_ORIG_CURR_NAME
		,BK.lob_name
		,BK.AccidentYear
		,BK.aslob  
		,CASE Bk.assumed_ceded_flg when 'C' then 'Ceded' when 'A' then 'Assumed' end  as TIRS_UW_ASSM_CEDED_NAME
		,Bk.reg_date 
		,'N/A' as Claim_NBR
		, CAST(TREATY_NBR AS VARCHAR(255)) as  TIRS_CLM_CD
		,'' as CatCode
		, '' as CAT_KEY
		,solvency_II_regulatory_key
		,NULL AS CLAIMLOSSDATE
		,  cast('N/A' as varchar(250))  AS adjustmenttype,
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
		--CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.SUMMABLE_NO_CLM_RBT END,0)as Money)  AS SUMMABLE_NO_CLM_RBT , 
		--CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.SUMMABLE_NO_CLM_RBT_USD END,0)as Money)  AS SUMMABLE_NO_CLM_RBT_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.SUMMABLE_funds_released_losses END,0)as Money)  AS SUMMABLE_funds_released_losses ,
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.SUMMABLE_funds_released_losses_USD END,0)as Money)  AS SUMMABLE_funds_released_losses_USD ,
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.SUMMABLE_reinstatement_premium END,0)as Money)  AS SUMMABLE_reinstatement_premium ,
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else PC.SUMMABLE_reinstatement_premium_USD END,0)as Money)  AS SUMMABLE_reinstatement_premium_USD ,
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else  OS.SUMMABLE_OS_LOSS END,0)as Money)  AS SUMMABLE_OS_LOSS , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else  OS.SUMMABLE_OS_LOSS_EXP END,0)as Money)  AS SUMMABLE_OS_LOSS_EXP , 

		--CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else  OS.SUMMABLE_OS_LOSS * RA.EXCHANGE_RATE  END,0)as Money)  AS SUMMABLE_OS_LOSS_USD , 
		--CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else  OS.SUMMABLE_OS_LOSS_EXP * RA.EXCHANGE_RATE END,0)as Money)  AS SUMMABLE_OS_LOSS_EXP_USD,
		
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else  OS.SUMMABLE_OS_LOSS_USD  END,0)as Money)  AS SUMMABLE_OS_LOSS_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then 0 else  OS.SUMMABLE_OS_LOSS_EXP_USD END,0)as Money)  AS SUMMABLE_OS_LOSS_EXP_USD,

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
		--CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.SUMMABLE_NO_CLM_RBT						else 0 END,0)as Money)  AS SUMMABLE_Ceded_NO_CLM_RBT , 
		--CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.SUMMABLE_NO_CLM_RBT_USD					else 0 END,0)as Money)  AS SUMMABLE_Ceded_NO_CLM_RBT_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.SUMMABLE_funds_released_losses			else 0 END,0)as Money)  AS SUMMABLE_Ceded_funds_released_losses , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.SUMMABLE_funds_released_losses_USD		else 0 END,0)as Money)  AS SUMMABLE_Ceded_funds_released_losses_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.SUMMABLE_reinstatement_premium			else 0 END,0)as Money)  AS SUMMABLE_Ceded_reinstatement_premium , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then PC.SUMMABLE_reinstatement_premium_USD		else 0 END,0)as Money)  AS SUMMABLE_Ceded_reinstatement_premium_USD , 
		
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then OS.SUMMABLE_OS_LOSS							else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then OS.SUMMABLE_OS_LOSS_EXP						else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS_EXP , 
		--CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then OS.SUMMABLE_OS_LOSS * RA.EXCHANGE_RATE		else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS_USD , 
		--CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then OS.SUMMABLE_OS_LOSS_EXP * RA.EXCHANGE_RATE	else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS_EXP_USD,
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then OS.SUMMABLE_OS_LOSS_USD		else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS_USD , 
		CAST(isnull(CASE  BK.assumed_ceded_flg  WHEN 'C' then OS.SUMMABLE_OS_LOSS_EXP_USD 	else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS_EXP_USD 
		
		from #base_Key BK 
		LEFT JOIN #ACCOUNTING_LOSS_PAID_AY PC on BK.CONTRACT_NBR=PC.CONTRACT_NBR and BK.LOB_NAME=PC.LOB_NAME and ISNULL(BK.AccidentYear,'')=ISNULL(PC.AccidentYear,'') and BK.TIRS_ORIG_CURR_CD=PC.TIRS_ORIG_CURR_CD AND   BK.reg_date=PC.reg_date and BK.assumed_ceded_flg=PC.assumed_ceded_flg
		LEFT JOIN #OS_LOSS_AY OS on BK.CONTRACT_NBR=OS.CONTRACT_NBR and BK.LOB_NAME=OS.LOB_NAME and ISNULL(BK.AccidentYear,'')=ISNULL(OS.AccidentYear,'') 
		AND BK.TIRS_ORIG_CURR_CD=OS.TIRS_ORIG_CURR_CD and BK.reg_date= OS.reg_date   and BK.assumed_ceded_flg=OS.assumed_ceded_flg
		union all
		SELECT P.TREATY_NBR, P.underwriting_YEAR,P.CEDED_CONTRACT_NBR, P.CONTRACT_NBR, P.TIRS_ORIG_CURR_CD ,P.TIRS_ORIG_CURR_NAME,P.TIRS_LOB_NAME 
		,P.AccidentYear
		, P.aslob,
		CASE P.assumed_ceded_flg when 'C' then 'Ceded' when 'A' then 'Assumed' end  as TIRS_UW_ASSM_CEDED_NAME
		,P.Reg_Date, P.Claim_NBR, P.TIRS_CLM_CD,P.CatCode
		,P.CAT_KEY
		,solvency_II_regulatory_key
		,CLAIMLOSSDATE
		,'N/A' AS adjustmenttype,
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else P.SUMMABLE_LOSS_PAID END,0) as Money) AS Summable_LOSS_PAID , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else P.SUMMABLE_LOSS_PAID_USD END,0) as Money) AS SUMMABLE_LOSS_PAID_USD , 
		CAST(0 as Money) ,
		CAST(0 as Money) ,
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else P.SUMMABLE_LAE END,0) as Money) AS SUMMABLE_LAE , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else P.SUMMABLE_LAE_USD END,0) as Money)  AS SUMMABLE_LAE_USD , 
		CAST(0 as Money) AS SUMMABLE_CASH_LOSS_ADV_AMT ,
		CAST(0 as Money) AS SUMMABLE_CASH_LOSS_ADV_AMT_USD,
		CAST(0 as Money) AS SUMMABLE_CASH_LOSS_REFUND,
		CAST(0 as Money) AS SUMMABLE_CASH_LOSS_REFUND_USD,
		CAST(0 as Money) AS SUMMABLE_funds_released_losses,
		CAST(0 as Money) AS SUMMABLE_funds_released_losses_USD,
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else P.SUMMABLE_reinstatement_premium END,0) as Money) AS SUMMABLE_reinstatement_premium , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else P.SUMMABLE_reinstatement_premium_USD END,0) as Money)  AS SUMMABLE_reinstatement_premium_USD , 
		
		--CAST(0 as Money),
		--CAST(0 as Money),
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else SUMMABLE_OS_LOSS END,0)as Money)  AS SUMMABLE_OS_LOSS , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else SUMMABLE_OS_LOSS_EXP END,0)as Money)  AS SUMMABLE_OS_LOSS_EXP , 

		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else SUMMABLE_OS_LOSS_USD			END,0)as Money)  AS SUMMABLE_OS_LOSS_USD , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then 0 else SUMMABLE_OS_LOSS_EXP_USD		END,0)as Money) AS SUMMABLE_OS_LOSS_EXP_USD,

		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then P.Summable_LOSS_PAID							else 0 END,0)as Money)  AS SUMMABLE_Ceded_LOSS_PAID , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then P.SUMMABLE_LOSS_PAID_USD						else 0  END,0)as Money)  AS SUMMABLE_Ceded_LOSS_PAID_USD , 
		CAST(0 as Money) AS SUMMABLE_Ceded_LOSS_EXP_PAID,
		CAST(0 as Money) AS SUMMABLE_Ceded_LOSS_EXP_PAID_USD,
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then P.SUMMABLE_LAE									else 0 END,0)as Money)  AS SUMMABLE_Ceded_LAE , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then P.SUMMABLE_LAE_USD								else 0 END,0)as Money)  AS SUMMABLE_Ceded_LAE_USD , 
		CAST(0 as Money) AS SUMMABLE_Ceded_CASH_LOSS_ADV_AMT,
		CAST(0 as Money) AS SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD,
		CAST(0 as Money) AS SUMMABLE_Ceded_CASH_LOSS_REFUND,
		CAST(0 as Money) AS SUMMABLE_Ceded_CASH_LOSS_REFUND_USD,
		CAST(0 as Money) AS SUMMABLE_Ceded_funds_released_losses,
		CAST(0 as Money) AS SUMMABLE_Ceded_funds_released_losses_USD,
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then P.SUMMABLE_reinstatement_premium else 0 END,0) as Money) AS SUMMABLE_Ceded_reinstatement_premium , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then P.SUMMABLE_reinstatement_premium_USD else 0 END,0) as Money)  AS SUMMABLE_Ceded_reinstatement_premium_USD , 
		
		--CAST(0 as Money),
		--CAST(0 as Money),
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then SUMMABLE_OS_LOSS								else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then SUMMABLE_OS_LOSS_EXP							else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS_EXP , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then SUMMABLE_OS_LOSS_USD							else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS_USD , 
		CAST(isnull(CASE  P.assumed_ceded_flg  WHEN 'C' then SUMMABLE_OS_LOSS_EXP_USD						else 0 END,0)as Money)  AS SUMMABLE_Ceded_OS_LOSS_EXP_USD 
		 FROM #CLM_LOSS_PAID_OSLR P
		 WHERE P.claim_description not in ('Informational Only', 'Sub Claim')  
		


		 UNION ALL

		 SELECT TREATY_NBR,
		 	UNDERWRITING_YEAR,	Ceded_CONTRACT_NBR,	CONTRACT_NBR,	TIRS_ORIG_CURR_CD,	TIRS_ORIG_CURR_NAME,	TIRS_LOB_NAME,	AccidentYear,	aslob
			,CASE assumed_ceded_flg when 'C' then 'Ceded' when 'A' then 'Assumed' end  as TIRS_UW_ASSM_CEDED_NAME	
			,reg_date,	Claim_NBR
			,TIRS_CLM_CD	,CatCode,	CAT_KEY,	solvency_II_regulatory_key, NULL AS CLAIMLOSSDATE, adjustmenttype
			,IIF(assumed_ceded_flg='C', 0, Summable_LOSS_PAID)
			,IIF(assumed_ceded_flg='C', 0, SUMMABLE_LOSS_PAID_USD)
			,0 SUMMABLE_LOSS_EXP_PAID,0 SUMMABLE_LOSS_EXP_PAID_USD
			,IIF(assumed_ceded_flg='C', 0, SUMMABLE_LAE)
			,IIF(assumed_ceded_flg='C', 0, SUMMABLE_LAE_USD)
			,0 SUMMABLE_CASH_LOSS_ADV_AMT,	0 SUMMABLE_CASH_LOSS_ADV_AMT_USD,0 SUMMABLE_CASH_LOSS_REFUND,0 SUMMABLE_CASH_LOSS_REFUND_USD--,0 SUMMABLE_NO_CLM_RBT,0 SUMMABLE_NO_CLM_RBT_USD
			,0 SUMMABLE_funds_released_losses,0 SUMMABLE_funds_released_losses_USD
			,IIF(assumed_ceded_flg='C', 0, SUMMABLE_reinstatement_premium)
			,IIF(assumed_ceded_flg='C', 0, SUMMABLE_reinstatement_premium_USD)
			
			,IIF(assumed_ceded_flg='C', 0, SUMMABLE_OS_LOSS)
			,IIF(assumed_ceded_flg='C', 0, SUMMABLE_OS_LOSS_EXP)
			,IIF(assumed_ceded_flg='C', 0,SUMMABLE_OS_LOSS_USD)
			,IIF(assumed_ceded_flg='C', 0, SUMMABLE_OS_LOSS_EXP_USD)
			
			,IIF(assumed_ceded_flg='C',Summable_LOSS_PAID,0 )
			,IIF(assumed_ceded_flg='C', SUMMABLE_LOSS_PAID_USD, 0)
			,0 SUMMABLE_LOSS_EXP_PAID,0 SUMMABLE_LOSS_EXP_PAID_USD
			,IIF(assumed_ceded_flg='C',SUMMABLE_LAE, 0)
			,IIF(assumed_ceded_flg='C',SUMMABLE_LAE_USD, 0 )
			,0 SUMMABLE_CASH_LOSS_ADV_AMT,	0 SUMMABLE_CASH_LOSS_ADV_AMT_USD,0 SUMMABLE_CASH_LOSS_REFUND,0 SUMMABLE_CASH_LOSS_REFUND_USD--,0 SUMMABLE_NO_CLM_RBT,0 SUMMABLE_NO_CLM_RBT_USD
			,0 SUMMABLE_Ceded_funds_released_losses,0 SUMMABLE_Ceded_funds_released_losses_USD
			,IIF(assumed_ceded_flg='C',SUMMABLE_reinstatement_premium, 0)
			,IIF(assumed_ceded_flg='C',SUMMABLE_reinstatement_premium_USD, 0)
			,IIF(assumed_ceded_flg='C',SUMMABLE_OS_LOSS, 0)
			,IIF(assumed_ceded_flg='C',SUMMABLE_OS_LOSS_EXP, 0)
			,IIF(assumed_ceded_flg='C',SUMMABLE_OS_LOSS_USD, 0)
			,IIF(assumed_ceded_flg='C',SUMMABLE_OS_LOSS_EXP_USD, 0 )
		
		  FROM #CLM_LOSS_PAID_OSLR_INFO

		)


		, TIRS_ACCONTING_PERIOD_T2_Code as
		(
			SELECT H.contract_NBR, COALESCE(AME.ActuarialLob,am.ActuarialLob) AS ActuarialLob,  H.RPT_OFF_NAME, TIM.[InsurerCode], H.lob_name, T2_code,H.T7_CODE,[T8_CODE],[T9_CODE],CLMS_PROCSS_CLM_DEPT,ICP_CEDED_FLG, P.Reg_Date,[MBU],[L01],[L02],[L03],[L06],[L07],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD]  FROM  
			#accounting_periods P 
			inner join edw_preprod.dbo.T_Code_history H  on DATEADD(DAY,1,P.Accounting_End_Date) > H.START_DATE and DATEADD(DAY,1,P.Accounting_End_Date) < H.end_date
			left join edw_staging..[TIRS_InsurerCodeMapping] TIM on H.RPT_OFF_NAME= TIM.[rpt_ofc_nm]
			LEFT JOIN EDW_Staging..TIRS_ActuarialLobMapping AM ON AM.rpt_ofc_nm=H.RPT_OFF_NAME AND AM.division_nm=H.DIV_NAME AND AM.dept_nm=H.DEPT_NAME AND AM.sub_dept_nm=H.SUB_DEPT_NAME  AND am.UNDERWRITING_YEAR=RIGHT(RTRIM(h.Contract_NBR),4) COLLATE DATABASE_DEFAULT
			LEFT JOIN EDW_Staging..TIRS_ActuarialLobMapping_Exceptions AME ON AME.CONTRACT_NBR=H.Contract_NBR
			WHERE P.reg_date < DATEADD(MONTH,1,GETDATE())
			AND EXISTS (SELECT 1 FROM #base_key BK WHERE BK.CONTRACT_NBR=H.Contract_NBR)
		)

		, L04_data AS (
		  SELECT H.TIRS_CLM_CD, H.CAT_KEY, H.CatCode,H.AccidentYear, H.L04, P.reg_date FROM #accounting_periods P
		  	inner join #TIRS_CATCODE_HISTORY H on DATEADD(DAY,1,P.Accounting_End_Date) > H.START_DATE and DATEADD(DAY,1,P.Accounting_End_Date) < H.end_date
		)


		SELECT DISTINCT
		C.TREATY_NBR,	C.UNDERWRITING_YEAR,	C.Ceded_CONTRACT_NBR,	C.CONTRACT_NBR,	C.TIRS_ORIG_CURR_CD,CAST('' AS VARCHAR(10)) COLLATE Latin1_General_CI_AI AS SETTL_CURR_CD,  C.TIRS_ORIG_CURR_NAME, C.lob_name
		, IIF(adjustmenttype IN ('minus informational'),C.accidentyear
		, ISNULL(L04_data.AccidentYear, C.AccidentYear)) AS AccidentYear 
		, C.aslob, C.TIRS_UW_ASSM_CEDED_NAME, C.reg_date, C.Claim_NBR	
		, C.TIRS_CLM_CD	
		, IIF(adjustmenttype IN ('minus informational'),C.CatCode,ISNULL(L04_data.CatCode,'')) AS CatCode	
		, IIF(adjustmenttype IN ('minus informational'),CAST(C.CAT_KEY AS VARCHAR(20)) ,ISNULL(l04_data.CAT_KEY,'')) AS CAT_KEY 
		, C.solvency_II_regulatory_key, C.CLAIMLOSSDATE, C.Summable_LOSS_PAID, C.SUMMABLE_LOSS_PAID_USD, C.SUMMABLE_LOSS_EXP_PAID , C.SUMMABLE_LOSS_EXP_PAID_USD
		, C.SUMMABLE_LAE, C.SUMMABLE_LAE_USD, C.SUMMABLE_CASH_LOSS_ADV_AMT, C.SUMMABLE_CASH_LOSS_ADV_AMT_USD, C.SUMMABLE_CASH_LOSS_REFUND, C.SUMMABLE_CASH_LOSS_REFUND_USD--, C.SUMMABLE_NO_CLM_RBT
		--, C.SUMMABLE_NO_CLM_RBT_USD	
		,C.SUMMABLE_funds_released_losses, C.SUMMABLE_funds_released_losses_USD
		,C.SUMMABLE_reinstatement_premium, C.SUMMABLE_reinstatement_premium_USD
		,C.SUMMABLE_OS_LOSS, C.SUMMABLE_OS_LOSS_EXP, C.SUMMABLE_OS_LOSS_USD, C.SUMMABLE_OS_LOSS_EXP_USD, C.Summable_Ceded_LOSS_PAID, C.SUMMABLE_Ceded_LOSS_PAID_USD
		, C.SUMMABLE_Ceded_LOSS_EXP_PAID, C.SUMMABLE_Ceded_LOSS_EXP_PAID_USD, C.SUMMABLE_Ceded_LAE, C.SUMMABLE_Ceded_LAE_USD, C.SUMMABLE_Ceded_CASH_LOSS_ADV_AMT, C.SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD
		, C.SUMMABLE_Ceded_CASH_LOSS_REFUND, C.SUMMABLE_Ceded_CASH_LOSS_REFUND_USD
		--, C.SUMMABLE_Ceded_NO_CLM_RBT, C.SUMMABLE_Ceded_NO_CLM_RBT_USD
		, C.SUMMABLE_Ceded_funds_released_losses, C.SUMMABLE_Ceded_funds_released_losses_USD
		, C.SUMMABLE_Ceded_OS_LOSS, C.SUMMABLE_Ceded_OS_LOSS_EXP 
		, C.SUMMABLE_Ceded_OS_LOSS_USD, C.SUMMABLE_Ceded_OS_LOSS_EXP_USD
		, C.SUMMABLE_Ceded_reinstatement_premium, c.SUMMABLE_Ceded_reinstatement_premium_USD
		, CAST ('TIRS'as varchar(20)) as [Source], AdjustmentType, H.t2_code as financial_lob,H.T7_CODE, H.T8_code,H.[T9_CODE],H.insurercode
		,CLMS_PROCSS_CLM_DEPT
		,ICP_CEDED_FLG
		,RPT_OFF_NAME
		, H.ActuarialLob
		, [MBU],[L01],[L02],[L03]
		, cast (IIF(adjustmenttype IN ('minus informational'), CAST( C.accidentyear AS VARCHAR(4)) , ISNULL(L04_data.L04, CAST(C.AccidentYear AS VARCHAR(4)) )) AS VARCHAR(20)) AS L04
		, [L06],[l07],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD]
		, RPTCURR1 = CAST( iif (R.K1CURRENCY_CODE='USD',1, ROrig.ExchangeRate) * (1/NULLIF(RT1.ExchangeRate,0))  AS FLOAT)
		, RPTCURR2=  CAST( IIF (R.K1CURRENCY_CODE='USD',1, ROrig.ExchangeRate) * (1/NULLIF(RT2.ExchangeRate,0))  AS FLOAT)
		,SETTL_RPTCURR1 = CAST(NULL AS FLOAT)
		,SETTL_RPTCURR2 = CAST(NULL AS FLOAT)
		,Summable_SETTL_LOSS_PAID  = CAST(NULL AS money)
		,Summable_SETTL_LAE= CAST(NULL AS money)
	    INTO #CLM_LOAD 
		from CLM_LOAD C
		left join TIRS_ACCONTING_PERIOD_T2_Code H 
		on	C.contract_nbr=H.contract_nbr 
		and C.reg_date =H.Reg_date
		and C.lob_name =H.lob_name
	    LEFT JOIN L04_data ON L04_data.TIRS_CLM_CD=C.TIRS_CLM_CD AND l04_data.reg_date=C.reg_date AND  c.claim_NBR <>'N/A'--  C.TIRS_CLM_CD <> C.Treaty_NBR
		LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE R ON C.TIRS_ORIG_CURR_CD  =R.TIRS_CURRENCY_CODE  AND R.K1PERIOD_OF_TIME =C.reg_date
		LEFT JOIN #LGCUnique Rorig ON Rorig.ISOCode COLLATE DATABASE_DEFAULT=R.K1CURRENCY_CODE  AND Rorig.JoinDate = C.reg_date
		LEFT JOIN #LGCUnique RT1 ON RT1.ISOCode COLLATE DATABASE_DEFAULT=H.RPTCURR1_CD  AND RT1.JoinDate = C.reg_date
		LEFT JOIN #LGCUnique RT2 ON RT2.ISOCode COLLATE DATABASE_DEFAULT=H.RPTCURR2_CD  AND RT2.JoinDate = C.reg_date
		--OUTER APPLY (  SELECT TOP 1 * FROM  #LGC Rorig where Rorig.ISOCode COLLATE DATABASE_DEFAULT=R.K1CURRENCY_CODE  AND Rorig.JoinMonth=FORMAT(C.reg_date, 'yyyy/MM', 'en-US' )) Rorig
		--OUTER APPLY (  SELECT TOP 1 * FROM  #LGC RT1 where RT1.ISOCode COLLATE DATABASE_DEFAULT=H.RPTCURR1_CD   AND RT1.JoinMonth=FORMAT(C.reg_date, 'yyyy/MM', 'en-US' )) RT1
		--OUTER APPLY (  SELECT TOP 1 * FROM  #LGC RT2 where RT2.ISOCode COLLATE DATABASE_DEFAULT=H.RPTCURR2_CD   AND RT2.JoinMonth=FORMAT(C.reg_date, 'yyyy/MM', 'en-US' )) RT2


		-- Add Openbox Assumed Data
		;with Mapping as (
		SELECT distinct 
		plcy_SRC,RPT_OFF_NAME, DIV_NAME,SUB_DEPT_CD,PRO_RATA_XOL_NAME,TRTY_FAC_NAME,DEPT_NAME, DEPT_CD,ICPFLAG,CEDNG_COMPANY_NAME,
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
		   ,settl_curr_cd
           ,[TIRS_ORIG_CURR_NAME]
           ,[lob_name]
		   ,ActuarialLob
           ,[AccidentYear]
           ,[aslob]
           ,[TIRS_UW_ASSM_CEDED_NAME]
		   ,ICP_CEDED_FLG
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
		   ,[MBU],[L01],[L02],[L03],[L04], [L06],[L07],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD],[RPTCURR1] ,RPTCURR2
		   ,SETTL_RPTCURR1
		   ,SETTL_RPTCURR2
		   ,Summable_SETTL_LOSS_PAID 
		   ,Summable_SETTL_LAE
		   )	
		SELECT 'OB' as [TREATY_NBR],yoa as [UNDERWRITING_YEAR], M.contract_NBR,
		R.OrigCurrCode AS [TIRS_ORIG_CURR_CD]
		,isnull(R.SettCurrCode,'') as SettCurrCode
		,ROE.CURRENCY_NAME AS TIRS_ORIG_CURR_NAME
		--,'UNITED STATES DOLLAR' as [TIRS_ORIG_CURR_NAME]
		,'N/A' as [lob_name]
		,M.ActuarialLob
		,isnull(year(dateofloss),yoa) as [AccidentYear] 
		,0 as [aslob]
		,'N/A' as [TIRS_UW_ASSM_CEDED_NAME]
		,M.ICPFLAG
		--,DATEADD(dd, -DAY(ClaimMovementDate) + 1, ClaimMovementDate) reg_date
		,accounting_Period_date as reg_date
		--,isnull(accounting_Period_date,DATEADD(dd, -DAY(ClaimMovementDate) + 1, ClaimMovementDate)) as reg_date
		,'N/A' as Claim_NBR
		,isnull(CONVERT(nvarchar(30), dateofloss, 101)	,yoa) + isnull(CATCODE,'') as TIRS_CLM_CD
		,'' as [CatCode]
		, ISNULL(NULLIF(CATCODE,'-9999'),'') as [CAT_KEY]
		--, CAST(dateofloss AS DATETIME)  AS CLAIMLOSSDATE
		,CAST(SUM(CASE WHEN ClaimMovementTypeCode<>'ALA' then totalPaidUSD else 0 END) as money)  as [SUMMABLE_LOSS_PAID_USD] 
		,CAST(SUM(CASE WHEN ClaimMovementTypeCode='ALA' then totalPaidUSD else 0 END) as money) as [SUMMABLE_LAE_USD]
		,CAST(SUM(TOTALOUTSTANDINGUSD)/**-1*/ as money) as [SUMMABLE_OS_LOSS_USD]

		,CAST(SUM(CASE WHEN ClaimMovementTypeCode<>'ALA' then totalPaidOriginal else 0 END) as money)  as [SUMMABLE_LOSS_PAID] 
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
		,'LYC','LSL'
		,LMAP.L02--,'RIN'
		,LMAP.l03 
		,DL4M.l4
		,'LLON' as L06
		,SOLII_L.Fairfax_LOB_LCode+isnull(CM.FairFaxAbbrv_Code,'ZZZ') collate database_default AS L07
		,yoa as l10
		,'OPENBOX' as gd1
		,'GBP' as [RPTCURR1_CD]
		,NULL
		,RPTCURR1	    = CAST( iif (R.OrigCurrCode='USD',1, RA.EXCHANGERATE) *( 1/RT1.EXCHANGERATE) AS FLOAT) 
		,NULL AS RPTCURR2
		,SETTL_RPTCURR1 = CAST( iif (R.SettCurrCode='USD',1, SRA.EXCHANGERATE) *( 1/SRT1.EXCHANGERATE) AS FLOAT)  
		,NULL AS SETTL_RPTCURR1
		,CAST(SUM(CASE WHEN ClaimMovementTypeCode<>'ALA' then TotalPaidSettlement else 0 END) as money)  as Summable_SETTL_LOSS_PAID
		,CAST(SUM(CASE WHEN ClaimMovementTypeCode='ALA' then TotalPaidSettlement  else 0 END) as money) as Summable_SETTL_LAE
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

		  left join EDW_PREPROD..solvency_II_regulatory_lookup SOLII_L on SOLII_L.solvency_II_regulatory_key=solII.solvency_II_regulatory_key
		  left join MDS.MDM.Ceding_Company CM on CM.Code=M.CEDNG_COMPANY_NAME collate database_default

		  	OUTER APPLY ( SELECT TOP 1 * FROM  DM_DataStandard.TIRS.l02_L03_mapping LMAP WHERE 1=1
				AND ISNULL(NULLIF(CAST( LMAP.rpt_ofc_nm		AS VARCHAR(100)),'%') ,ISNULL(M.RPT_OFF_NAME COLLATE DATABASE_DEFAULT,''))			 = ISNULL(M.RPT_OFF_NAME COLLATE DATABASE_DEFAULT,'')
				AND ISNULL(NULLIF(CAST( LMAP.DIV_NAME		AS VARCHAR(100)),'%') ,ISNULL(M.DIV_NAME COLLATE DATABASE_DEFAULT ,''))				 = ISNULL(M.DIV_NAME COLLATE DATABASE_DEFAULT,'')
				AND ISNULL(NULLIF(CAST( LMAP.DEPT_NAME		AS VARCHAR(100)),'%') ,ISNULL(M.DEPT_NAME COLLATE DATABASE_DEFAULT ,''))			 = ISNULL(M.DEPT_NAME COLLATE DATABASE_DEFAULT,'')
				AND ISNULL(NULLIF(CAST( LMAP.SUB_DEPT_NAME  AS VARCHAR(100)),'%') ,ISNULL(M.SUB_DEPT_NAME COLLATE DATABASE_DEFAULT,''))			 = ISNULL(M.SUB_DEPT_NAME COLLATE DATABASE_DEFAULT,'')
				AND ISNULL(NULLIF(CAST( LMAP.YearOfAccount  AS VARCHAR(100)),'%') ,ISNULL(cast (R.YOA COLLATE DATABASE_DEFAULT AS char(4))  ,'')) = ISNULL(cast (R.YOA COLLATE DATABASE_DEFAULT as char(4)) ,'')
				AND ISNULL(NULLIF(CAST( LMAP.t9			    AS VARCHAR(100)),'%') ,ISNULL(M.t9_code  COLLATE DATABASE_DEFAULT,''))				 = ISNULL(M.t9_code COLLATE DATABASE_DEFAULT,'')
				AND ISNULL(NULLIF(CAST( LMAP.PolicySource   AS VARCHAR(100)),'%') ,ISNULL(M.PLCY_SRC  COLLATE DATABASE_DEFAULT,''))				 = ISNULL(M.PLCY_SRC COLLATE DATABASE_DEFAULT,'')
				ORDER BY Priority_Key DESC 
			) LMAP
		OUTER APPLY (SELECT TOP 1 * FROM  DM_DataStandard.dbo.L4Mapping DL4M WHERE  ISNULL(NULLIF(DL4M.accidentyear,'%'),ISNULL(YEAR(R.DateOfLoss),'') ) = ISNULL(YEAR(R.DateOfLoss),'')
																		AND ISNULL(NULLIF(DL4M.cat_key,'%'),coalesce(R.CatCode,'') ) = coalesce(R.CatCode,'')
																		AND ISNULL(NULLIF(DL4M.Source_System,'%'),'Openbox')= 'Openbox'  
		 ORDER BY Priority_Key DESC  ) DL4M
		LEFT JOIN #LGC RA ON RA.ISOCode COLLATE DATABASE_DEFAULT=R.OrigCurrCode  AND RA.JoinMonth=FORMAT(accounting_Period_date, 'yyyy/MM', 'en-US' )
		LEFT JOIN #LGC RT1 ON RT1.ISOCode COLLATE DATABASE_DEFAULT='GBP' AND RT1.JoinMonth=FORMAT(accounting_Period_date, 'yyyy/MM', 'en-US' )
		
		LEFT JOIN #LGC SRA ON SRA.ISOCode COLLATE DATABASE_DEFAULT=R.SettCurrCode  AND SRA.JoinMonth=FORMAT(accounting_Period_date, 'yyyy/MM', 'en-US' )
		LEFT JOIN #LGC SRT1 ON SRT1.ISOCode COLLATE DATABASE_DEFAULT='GBP' AND SRT1.JoinMonth=FORMAT(accounting_Period_date, 'yyyy/MM', 'en-US' )
		OUTER APPLY (SELECT TOP 1 ROE.TIRS_CURRENCY_CODE, ROE.CURRENCY_NAME  FROM EDW_PREPROD.dbo.EDW_TIRS_ROE   ROE WHERE R.OrigCurrCode=ROE.TIRS_CURRENCY_CODE ORDER BY ROE.K1PERIOD_OF_TIME desc)	 ROE	
		WHERE R.businesstype='Assumed'
		and R.PolicySource='Openbox'
		group by M.ActuarialLob, M.contract_NBR,M.T7_Code, yoa,isnull(year(dateofloss),yoa),solII.solvency_II_regulatory_key,dateofloss,ROE.CURRENCY_NAME,SOLII_L.Fairfax_LOB_LCode+isnull(CM.FairFaxAbbrv_Code,'ZZZ') collate database_default,

		accounting_Period_date, isnull(CONVERT(nvarchar(30), dateofloss, 101)	,yoa) + isnull(CATCODE,'')
		,CATCODE,M.financial_lob,M.T8_Code,M.t9_code, M.insurercode	,M.ICPFLAG
		,LMAP.L02
		,LMAP.L03,DL4M.l4, CAST( iif (R.OrigCurrCode='USD',1, RA.EXCHANGERATE) *( 1/RT1.EXCHANGERATE) AS FLOAT) 	,M.RPT_OFF_NAME,R.OrigCurrCode, R.SettCurrCode
						 , CAST( iif (R.SettCurrCode='USD',1, SRA.EXCHANGERATE) *( 1/SRT1.EXCHANGERATE) AS FLOAT)  



	
;WITH a AS (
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
	
	,H.l06
	, priorL06= LAG(L06 ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

	,H.L07
	, priorL07= LAG(L07 ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)
	
	,H.L10
	, priorL10= LAG(L10 ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

	,H.RPTCURR1_CD
	, priorRPTCURR1_CD= LAG(RPTCURR1_CD ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

	,H.RPTCURR2_CD
	, priorRPTCURR2_CD= LAG(RPTCURR2_CD ) OVER (PARTITION BY H.Contract_NBR ,H.lob_name ORDER BY P.accounting_period_date)

	FROM 
	Insight.dbo.accounting_periods P 
	INNER JOIN EDW_PREPROD..T_Code_History  H ON  DATEADD(DAY,1,P.accounting_period_close_date) > H.START_DATE and DATEADD(DAY,1,P.accounting_period_close_date) < H.end_date		
		LEFT JOIN EDW_Staging..TIRS_ActuarialLobMapping AM ON AM.rpt_ofc_nm=H.RPT_OFF_NAME AND AM.division_nm=H.DIV_NAME AND AM.dept_nm=H.DEPT_NAME AND AM.sub_dept_nm=H.SUB_DEPT_NAME  AND AM.UNDERWRITING_YEAR=RIGHT(RTRIM(h.Contract_NBR),4) COLLATE DATABASE_DEFAULT
		LEFT JOIN EDW_Staging..TIRS_ActuarialLobMapping_Exceptions AME ON AME.CONTRACT_NBR=H.Contract_NBR 
		LEFT JOIN EDW_Staging..TIRS_InsurerCodeMapping IM ON IM.rpt_ofc_nm=H.RPT_OFF_NAME
	WHERE   P.accounting_period_date < GETDATE()+45
	AND EXISTS (SELECT 1 FROM #base_key BK WHERE BK.CONTRACT_NBR=H.Contract_NBR)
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
	 IIF(ICP_CEDED_FLG			 <> priorICP_CEDED_FLG, 'ICP_CEDED_FLG-','') + 
	 IIF(a.RPT_OFF_NAME			 <> priorRPT_OFF_NAME, 'RPT_OFF_NAME-','') + 
	 IIF(GD1					 <> priorGD1, 'GD1-','') + 
	 IIF(RPTCURR1_CD			 <> priorRPTCURR1_CD, 'RPTCURR1_CD-','') + 
	 IIF(RPTCURR2_CD			 <> priorRPTCURR2_CD, 'RPTCURR2_CD-','') + 
	 IIF(MBU					 <> priormbu, 'MBU-','') + 
	 IIF(L01					 <> priorL01, 'L01-','') + 
	 IIF(l02					 <> priorl02, 'l02-','') + 
	 IIF(l03					 <> priorl03, 'l03-','') + 
	 IIF(L06					 <> priorL06, 'L06-','') + 
	 iif(L07					 <> priorL07, 'L07-','') + 
	 IIF(L10					 <> priorL10, 'L10-','') +  'Flip' collate Latin1_General_CI_AI AS AdjustmentType -- FORMAT( a.reg_DATE, 'MM/yy', 'en-US' ) +
	FROM  A WHERE 
	(
		actuariallob			 <> prioractuariallob
	OR InsurerCode				 <> priorInsurerCode
	OR T2_CODE					 <> priorT2_code
	OR T7_CODE					 <> priorT7_CODE
	OR T9_CODE					 <> priorT9_CODE
	OR T8_CODE					 <> priorT8_CODE
	--OR ASLOB					 <> priorASLOB
	OR CLMS_PROCSS_CLM_DEPT      <> priorCLMS_PROCSS_CLM_DEPT
	OR ICP_CEDED_FLG			 <> ICP_CEDED_FLG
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
U.settl_curr_cd,
U.TIRS_ORIG_CURR_NAME,	
U.lob_name,	
U.AccidentYear,	
B.aslob,	
B.CLMS_PROCSS_CLM_DEPT,	
B.ICP_CEDED_FLG,
U.TIRS_UW_ASSM_CEDED_NAME,	
B.reg_date,	
U.TIRS_CLM_CD,	
U.CAT_KEY,	
U.Summable_LOSS_PAID,	
U.SUMMABLE_LOSS_PAID_USD,	
U.SUMMABLE_LOSS_EXP_PAID,	
U.SUMMABLE_LOSS_EXP_PAID_USD,	
U.SUMMABLE_LAE,	
U.SUMMABLE_LAE_USD,	
U.SUMMABLE_CASH_LOSS_ADV_AMT,	
U.SUMMABLE_CASH_LOSS_ADV_AMT_USD,	
U.SUMMABLE_CASH_LOSS_REFUND,	
U.SUMMABLE_CASH_LOSS_REFUND_USD,	
--U.SUMMABLE_NO_CLM_RBT,	
--U.SUMMABLE_NO_CLM_RBT_USD,	
U.SUMMABLE_funds_released_losses,
U.SUMMABLE_funds_released_losses_USD,
U.SUMMABLE_reinstatement_premium,
U.SUMMABLE_reinstatement_premium_USD,
U.SUMMABLE_OS_LOSS,	
U.SUMMABLE_OS_LOSS_EXP,	
U.SUMMABLE_OS_LOSS_USD,	
U.SUMMABLE_OS_LOSS_EXP_USD,	
U.Summable_Ceded_LOSS_PAID,	
U.SUMMABLE_Ceded_LOSS_PAID_USD,	
U.SUMMABLE_Ceded_LOSS_EXP_PAID,	
U.SUMMABLE_Ceded_LOSS_EXP_PAID_USD,	
U.SUMMABLE_Ceded_LAE,	
U.SUMMABLE_Ceded_LAE_USD,	
U.SUMMABLE_Ceded_CASH_LOSS_ADV_AMT,	
U.SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD,	
U.SUMMABLE_Ceded_CASH_LOSS_REFUND,	
U.SUMMABLE_Ceded_CASH_LOSS_REFUND_USD,	
--U.SUMMABLE_Ceded_NO_CLM_RBT,	
--U.SUMMABLE_Ceded_NO_CLM_RBT_USD,	
U.SUMMABLE_Ceded_funds_released_losses,
U.SUMMABLE_Ceded_funds_released_losses_USD,
U.SUMMABLE_Ceded_reinstatement_premium,
U.SUMMABLE_Ceded_reinstatement_premium_USD,
U.SUMMABLE_Ceded_OS_LOSS,	
U.SUMMABLE_Ceded_OS_LOSS_EXP,	
U.SUMMABLE_Ceded_OS_LOSS_USD,	
U.SUMMABLE_Ceded_OS_LOSS_EXP_USD,	
U.Source,	
'' MATCH_SOURCE_FLAG,	
IIF( ISNULL(NULLIF(U.AdjustmentType,'N/A'),'')='','',ISNULL(NULLIF(U.AdjustmentType,'N/A'),'')+' -') +  B.AdjustmentType +' '+  FORMAT( B.reg_DATE, 'MM/yy', 'en-US' ) + ' Plus from '+FORMAT( U.reg_DATE, 'MM/yy', 'en-US' ) AS AdjustmentType,
B.actuariallob,
B.T2_CODE,	
B.T7_CODE,	
B.T8_CODE,	
B.T9_CODE,	
B.InsurerCode,	
'' AS Unmatched_Fields,	
U.Claim_NBR,	
U.CatCode,	
--ID,	
U.solvency_II_regulatory_key,	
U.CEDED_CONTRACT_NBR,	
B.MBU,	
B.L01,	
B.L02,	
B.L03,	
U.L04,	
NULL as	L05,
B.L06,	
B.L07,
NULL as	L08,
NULL as	L09,
B.L10,	
B.GD1 + ' ADJ' AS GD1,	
RPTCURR1 = CAST( iif (R.K1CURRENCY_CODE='USD',1, ROrig.ExchangeRate) * (1/NULLIF(RT1.ExchangeRate,0))  AS FLOAT),	
B.RPTCURR1_CD,	
RPTCURR2=  CAST( IIF (R.K1CURRENCY_CODE='USD',1, ROrig.ExchangeRate) * (1/NULLIF(RT2.ExchangeRate,0))  AS FLOAT),
B.RPTCURR2_CD,	
B.RPT_OFF_NAME,
settl_RPTCURR1 = CAST( iif (SR.K1CURRENCY_CODE='USD',1, SROrig.ExchangeRate) * (1/NULLIF(SRT1.ExchangeRate,0))  AS FLOAT),	
settl_RPTCURR2=  CAST( IIF (SR.K1CURRENCY_CODE='USD',1, SROrig.ExchangeRate) * (1/NULLIF(SRT2.ExchangeRate,0))  AS FLOAT),
U.Summable_SETTL_LOSS_PAID,
U.Summable_SETTL_LAE
INTO #TOPSIDES
 FROM  B
INNER JOIN #CLM_LOAD U ON  B.reg_DATE > U.reg_date AND B.Contract_NBR=U.CONTRACT_NBR AND B.lob_name=U.lob_name
LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE R ON U.TIRS_ORIG_CURR_CD  =R.TIRS_CURRENCY_CODE  AND R.K1PERIOD_OF_TIME =U.reg_date
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC Rorig where Rorig.ISOCode COLLATE DATABASE_DEFAULT=R.K1CURRENCY_CODE  AND Rorig.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' )) Rorig
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC RT1 where RT1.ISOCode COLLATE DATABASE_DEFAULT=B.RPTCURR1_CD   AND RT1.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' )) RT1
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC RT2 where RT2.ISOCode COLLATE DATABASE_DEFAULT=B.RPTCURR2_CD   AND RT2.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' )) RT2

LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE SR ON U.settl_curr_cd COLLATE DATABASE_DEFAULT  =SR.TIRS_CURRENCY_CODE COLLATE DATABASE_DEFAULT  AND SR.K1PERIOD_OF_TIME =U.reg_date
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC SRorig where SRorig.ISOCode COLLATE DATABASE_DEFAULT=SR.K1CURRENCY_CODE  AND SRorig.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' )) SRorig
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC SRT1 where SRT1.ISOCode COLLATE DATABASE_DEFAULT=B.RPTCURR1_CD   AND SRT1.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' ))SRT1
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC SRT2 where SRT2.ISOCode COLLATE DATABASE_DEFAULT=B.RPTCURR2_CD   AND SRT2.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' ))SRT2
WHERE 
U.Summable_LOSS_PAID  <> 0 OR	U.SUMMABLE_LOSS_PAID_USD <> 0 OR U.SUMMABLE_LOSS_EXP_PAID<> 0 OR	U.SUMMABLE_LOSS_EXP_PAID_USD<> 0 OR		
U.SUMMABLE_LAE<> 0 OR	U.SUMMABLE_LAE_USD<> 0 OR	U.SUMMABLE_CASH_LOSS_ADV_AMT<> 0 OR	U.SUMMABLE_CASH_LOSS_ADV_AMT_USD<> 0 OR	
U.SUMMABLE_CASH_LOSS_REFUND<> 0 OR	U.SUMMABLE_CASH_LOSS_REFUND_USD<> 0 OR--	U.SUMMABLE_NO_CLM_RBT<> 0 OR U.SUMMABLE_NO_CLM_RBT_USD<> 0 OR	
U.SUMMABLE_funds_released_losses<>0 OR SUMMABLE_funds_released_losses_USD<>0 OR
U.SUMMABLE_reinstatement_premium<>0 OR SUMMABLE_reinstatement_premium_USD<>0 OR
U.SUMMABLE_OS_LOSS<> 0 OR	U.SUMMABLE_OS_LOSS_EXP<> 0 OR	U.SUMMABLE_OS_LOSS_USD<> 0 OR	U.SUMMABLE_OS_LOSS_EXP_USD<> 0 OR	
U.Summable_Ceded_LOSS_PAID<> 0 OR	U.SUMMABLE_Ceded_LOSS_PAID_USD<> 0 OR	U.SUMMABLE_Ceded_LOSS_EXP_PAID<> 0 OR	U.SUMMABLE_Ceded_LOSS_EXP_PAID_USD<> 0 OR	
U.SUMMABLE_Ceded_LAE<> 0 OR	U.SUMMABLE_Ceded_LAE_USD<> 0 OR	U.SUMMABLE_Ceded_CASH_LOSS_ADV_AMT<> 0 OR	U.SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD<> 0 OR	U.SUMMABLE_Ceded_CASH_LOSS_REFUND<> 0 OR	
U.SUMMABLE_Ceded_CASH_LOSS_REFUND_USD<> 0 OR-- U.SUMMABLE_Ceded_NO_CLM_RBT<> 0 OR	U.SUMMABLE_Ceded_NO_CLM_RBT_USD<> 0 OR 
U.SUMMABLE_Ceded_funds_released_losses <> 0 OR SUMMABLE_Ceded_funds_released_losses_USD <> 0 OR
U.SUMMABLE_Ceded_reinstatement_premium <> 0 OR SUMMABLE_Ceded_reinstatement_premium_USD <> 0 OR
U.SUMMABLE_Ceded_OS_LOSS<> 0 OR	U.SUMMABLE_Ceded_OS_LOSS_EXP<> 0 OR	U.SUMMABLE_Ceded_OS_LOSS_USD<> 0 OR	U.SUMMABLE_Ceded_OS_LOSS_EXP_USD<> 0 OR
U.Summable_SETTL_LOSS_PAID <> 0 OR U.Summable_SETTL_LAE <> 0
UNION ALL 
SELECT 
U.TREATY_NBR,	
U.UNDERWRITING_YEAR,	
U.CONTRACT_NBR,	
U.TIRS_ORIG_CURR_CD,	
U.settl_curr_cd,
U.TIRS_ORIG_CURR_NAME,	
U.lob_name,	
U.AccidentYear,	
B.priorASLOB,	
B.priorCLMS_PROCSS_CLM_DEPT,
B.priorICP_CEDED_FLG,
U.TIRS_UW_ASSM_CEDED_NAME,	
B.reg_date,	
U.TIRS_CLM_CD,	
U.CAT_KEY,	
-U.Summable_LOSS_PAID,	
-U.SUMMABLE_LOSS_PAID_USD,	
-U.SUMMABLE_LOSS_EXP_PAID,	
-U.SUMMABLE_LOSS_EXP_PAID_USD,	
-U.SUMMABLE_LAE,	
-U.SUMMABLE_LAE_USD,	
-U.SUMMABLE_CASH_LOSS_ADV_AMT,	
-U.SUMMABLE_CASH_LOSS_ADV_AMT_USD,	
-U.SUMMABLE_CASH_LOSS_REFUND,	
-U.SUMMABLE_CASH_LOSS_REFUND_USD,	
---U.SUMMABLE_NO_CLM_RBT,	
---U.SUMMABLE_NO_CLM_RBT_USD,	
-U.SUMMABLE_funds_released_losses,
-U.SUMMABLE_funds_released_losses_USD,
-U.SUMMABLE_reinstatement_premium,
-U.SUMMABLE_reinstatement_premium_USD,
-U.SUMMABLE_OS_LOSS,	
-U.SUMMABLE_OS_LOSS_EXP,	
-U.SUMMABLE_OS_LOSS_USD,	
-U.SUMMABLE_OS_LOSS_EXP_USD,	
-U.Summable_Ceded_LOSS_PAID,	
-U.SUMMABLE_Ceded_LOSS_PAID_USD,	
-U.SUMMABLE_Ceded_LOSS_EXP_PAID,	
-U.SUMMABLE_Ceded_LOSS_EXP_PAID_USD,	
-U.SUMMABLE_Ceded_LAE,	
-U.SUMMABLE_Ceded_LAE_USD,	
-U.SUMMABLE_Ceded_CASH_LOSS_ADV_AMT,	
-U.SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD,	
-U.SUMMABLE_Ceded_CASH_LOSS_REFUND,	
-U.SUMMABLE_Ceded_CASH_LOSS_REFUND_USD,	
---U.SUMMABLE_Ceded_NO_CLM_RBT,	
---U.SUMMABLE_Ceded_NO_CLM_RBT_USD,	
-U.SUMMABLE_Ceded_funds_released_losses,
-U.SUMMABLE_Ceded_funds_released_losses_USD,
-U.SUMMABLE_Ceded_reinstatement_premium,
-U.SUMMABLE_Ceded_reinstatement_premium_USD,
-U.SUMMABLE_Ceded_OS_LOSS,	
-U.SUMMABLE_Ceded_OS_LOSS_EXP,	
-U.SUMMABLE_Ceded_OS_LOSS_USD,	
-U.SUMMABLE_Ceded_OS_LOSS_EXP_USD,	
U.Source,	
'' AS MATCH_SOURCE_FLAG,	
IIF( ISNULL(NULLIF(U.AdjustmentType,'N/A'),'')='','',ISNULL(NULLIF(U.AdjustmentType,'N/A'),'')+' -') +  B.AdjustmentType +' '+  FORMAT( B.reg_DATE, 'MM/yy', 'en-US' ) + ' Minus from '+FORMAT( U.reg_DATE, 'MM/yy', 'en-US' ) AS AdjustmentType ,
B.prioractuariallob,	
B.priorT2_CODE,	
B.priorT7_CODE,	
B.priorT8_CODE,	
B.priorT9_CODE,	
B.priorInsurerCode,	
'' AS Unmatched_Fields,	
U.Claim_NBR,	
U.CatCode,	
--ID,	
U.solvency_II_regulatory_key,	
U.CEDED_CONTRACT_NBR,	
B.priorMBU,	
B.priorL01,	
B.priorL02,	
B.priorL03,	
U.L04,	
NULL as	L05,
B.priorL06,	
B.priorL07,
NULL as	L08,
NULL as	L09,
B.priorL10,	
B.priorGD1 + ' ADJ' AS priorGD1,	
RPTCURR1 = CAST( iif (R.K1CURRENCY_CODE='USD',1, ROrig.ExchangeRate) * (1/NULLIF(RT1.ExchangeRate,0))  AS FLOAT),	
B.priorRPTCURR1_CD,	
RPTCURR2=  CAST( IIF (R.K1CURRENCY_CODE='USD',1, ROrig.ExchangeRate) * (1/NULLIF(RT2.ExchangeRate,0))  AS FLOAT),
B.priorRPTCURR2_CD,	
B.priorRPT_OFF_NAME,
SETTL_RPTCURR1 = CAST( iif (SR.K1CURRENCY_CODE='USD',1, SROrig.ExchangeRate) * (1/NULLIF(SRT1.ExchangeRate,0))  AS FLOAT),
SETTL_RPTCURR2=  CAST( IIF (SR.K1CURRENCY_CODE='USD',1, SROrig.ExchangeRate) * (1/NULLIF(SRT2.ExchangeRate,0))  AS FLOAT),
-U.Summable_SETTL_LOSS_PAID,
-U.Summable_SETTL_LAE
 FROM   B
INNER JOIN #CLM_LOAD U ON  B.reg_DATE > U.reg_date AND B.Contract_NBR=U.CONTRACT_NBR AND B.lob_name=U.lob_name
LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE R ON U.TIRS_ORIG_CURR_CD  =R.TIRS_CURRENCY_CODE  AND R.K1PERIOD_OF_TIME =U.reg_date
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC Rorig where Rorig.ISOCode COLLATE DATABASE_DEFAULT=R.K1CURRENCY_CODE  AND Rorig.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' )) Rorig
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC RT1 where RT1.ISOCode COLLATE DATABASE_DEFAULT=B.priorRPTCURR1_CD   AND RT1.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' )) RT1
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC RT2 where RT2.ISOCode COLLATE DATABASE_DEFAULT=B.priorRPTCURR2_CD   AND RT2.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' )) RT2
LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE SR ON U.settl_curr_cd COLLATE DATABASE_DEFAULT  =SR.TIRS_CURRENCY_CODE COLLATE DATABASE_DEFAULT  AND SR.K1PERIOD_OF_TIME =U.reg_date
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC SRorig where SRorig.ISOCode COLLATE DATABASE_DEFAULT=SR.K1CURRENCY_CODE  AND SRorig.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' )) SRorig
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC SRT1 where SRT1.ISOCode COLLATE DATABASE_DEFAULT=B.priorRPTCURR1_CD   AND SRT1.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' )) SRT1
		OUTER APPLY (  SELECT TOP 1 * FROM  #LGC SRT2 where SRT2.ISOCode COLLATE DATABASE_DEFAULT=B.priorRPTCURR2_CD   AND SRT2.JoinMonth=FORMAT(U.reg_date, 'yyyy/MM', 'en-US' )) SRT2

WHERE 
U.Summable_LOSS_PAID  <> 0 OR	U.SUMMABLE_LOSS_PAID_USD <> 0 OR U.SUMMABLE_LOSS_EXP_PAID<> 0 OR	U.SUMMABLE_LOSS_EXP_PAID_USD<> 0 OR		
U.SUMMABLE_LAE<> 0 OR	U.SUMMABLE_LAE_USD<> 0 OR	U.SUMMABLE_CASH_LOSS_ADV_AMT<> 0 OR	U.SUMMABLE_CASH_LOSS_ADV_AMT_USD<> 0 OR	
U.SUMMABLE_CASH_LOSS_REFUND<> 0 OR	U.SUMMABLE_CASH_LOSS_REFUND_USD<> 0 OR	--U.SUMMABLE_NO_CLM_RBT<> 0 OR U.SUMMABLE_NO_CLM_RBT_USD<> 0 OR	
U.SUMMABLE_funds_released_losses<>0 OR SUMMABLE_funds_released_losses_USD <> 0 OR
U.SUMMABLE_reinstatement_premium<>0 OR SUMMABLE_reinstatement_premium_USD <> 0 OR
U.SUMMABLE_OS_LOSS<> 0 OR	U.SUMMABLE_OS_LOSS_EXP<> 0 OR	U.SUMMABLE_OS_LOSS_USD<> 0 OR	U.SUMMABLE_OS_LOSS_EXP_USD<> 0 OR	
U.Summable_Ceded_LOSS_PAID<> 0 OR	U.SUMMABLE_Ceded_LOSS_PAID_USD<> 0 OR	U.SUMMABLE_Ceded_LOSS_EXP_PAID<> 0 OR	U.SUMMABLE_Ceded_LOSS_EXP_PAID_USD<> 0 OR	
U.SUMMABLE_Ceded_LAE<> 0 OR	U.SUMMABLE_Ceded_LAE_USD<> 0 OR	U.SUMMABLE_Ceded_CASH_LOSS_ADV_AMT<> 0 OR	U.SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD<> 0 OR	U.SUMMABLE_Ceded_CASH_LOSS_REFUND<> 0 OR	
U.SUMMABLE_Ceded_CASH_LOSS_REFUND_USD<> 0 OR-- U.SUMMABLE_Ceded_NO_CLM_RBT<> 0 OR	U.SUMMABLE_Ceded_NO_CLM_RBT_USD<> 0 OR 
U.SUMMABLE_Ceded_funds_released_losses <> 0 OR SUMMABLE_Ceded_funds_released_losses_USD <> 0 OR
U.SUMMABLE_Ceded_reinstatement_premium <> 0 OR SUMMABLE_Ceded_reinstatement_premium_USD <> 0 OR
U.SUMMABLE_Ceded_OS_LOSS<> 0 OR	U.SUMMABLE_Ceded_OS_LOSS_EXP<> 0 OR	U.SUMMABLE_Ceded_OS_LOSS_USD<> 0 OR	U.SUMMABLE_Ceded_OS_LOSS_EXP_USD<> 0 OR
U.Summable_SETTL_LOSS_PAID <> 0 OR U.Summable_SETTL_LAE <> 0;

	DROP TABLE IF EXISTS #TIRS_CATCODE_HISTORY_WITH_PRIOR

	SELECT tch.*
	INTO #TIRS_CATCODE_HISTORY_WITH_PRIOR
	FROM #TIRS_CATCODE_HISTORY tch
	INNER JOIN (
		SELECT tch.TIRS_CLM_CD
		FROM #TIRS_CATCODE_HISTORY tch
		GROUP BY tch.TIRS_CLM_CD
		HAVING COUNT(0) > 1
		) x
		ON x.TIRS_CLM_CD = tch.TIRS_CLM_CD

--DROP TABLE #B
--;WITH B AS (
	SELECT * ,
	 IIF(a.AccidentYear	 <> priorAccidentYear, 'AccidentYear-','') +
	 IIF(a.CatCode		 <> priorCatCode, 'CatCode-','') +
	 IIF(a.L04			 <> priorL04, 'L04-','')  +  'Flip' collate Latin1_General_CI_AI AS AdjustmentType
	 INTO #B
	FROM  
	(
		SELECT H.TIRS_CLM_CD,P.reg_DATE 

		, H.AccidentYear
		, priorAccidentYear= LAG(H.AccidentYear) OVER (PARTITION BY H.TIRS_CLM_CD ORDER BY P.reg_date)

		, H.CAT_KEY
		, priorCAT_KEY= LAG(H.CAT_KEY) OVER (PARTITION BY H.TIRS_CLM_CD ORDER BY P.reg_date)

		, H.CatCode
		, priorCatCode= LAG(H.CatCode) OVER (PARTITION BY H.TIRS_CLM_CD ORDER BY P.reg_date)

		, H.L04
		, priorL04= LAG(H.L04) OVER (PARTITION BY H.TIRS_CLM_CD ORDER BY P.reg_date)
		FROM 
		#accounting_periods P 
		INNER join #TIRS_CATCODE_HISTORY_WITH_PRIOR H on DATEADD(DAY,1,P.Accounting_End_Date) > H.START_DATE and DATEADD(DAY,1,P.Accounting_End_Date) < H.end_date
		where P.reg_date < GETDATE()+45
	 )
	 a WHERE 
	(
		AccidentYear	 <> priorAccidentYear
	OR  CatCode			 <> CatCode
	OR  L04				 <> priorL04
	)
--)
 --OPTION(MAXDOP 1)


CREATE clustered INDEX PIndex
ON #B (reg_DATE,TIRS_CLM_CD)
		


INSERT INTO #TOPSIDES
        ( 
		TREATY_NBR
		,UNDERWRITING_YEAR
		,CONTRACT_NBR
		,TIRS_ORIG_CURR_CD
		,settl_curr_cd
		,TIRS_ORIG_CURR_NAME
		,lob_name
		,AccidentYear
		,aslob
		,CLMS_PROCSS_CLM_DEPT
		,ICP_CEDED_FLG
		,TIRS_UW_ASSM_CEDED_NAME
		,reg_date
		,TIRS_CLM_CD
		,CAT_KEY
		,Summable_LOSS_PAID
		,SUMMABLE_LOSS_PAID_USD
		,SUMMABLE_LOSS_EXP_PAID
		,SUMMABLE_LOSS_EXP_PAID_USD
		,SUMMABLE_LAE
		,SUMMABLE_LAE_USD
		,SUMMABLE_CASH_LOSS_ADV_AMT
		,SUMMABLE_CASH_LOSS_ADV_AMT_USD
		,SUMMABLE_CASH_LOSS_REFUND
		,SUMMABLE_CASH_LOSS_REFUND_USD
		,SUMMABLE_funds_released_losses
		,SUMMABLE_funds_released_losses_USD
		,SUMMABLE_reinstatement_premium
		,SUMMABLE_reinstatement_premium_USD
		,SUMMABLE_OS_LOSS
		,SUMMABLE_OS_LOSS_EXP
		,SUMMABLE_OS_LOSS_USD
		,SUMMABLE_OS_LOSS_EXP_USD
		,Summable_Ceded_LOSS_PAID
		,SUMMABLE_Ceded_LOSS_PAID_USD
		,SUMMABLE_Ceded_LOSS_EXP_PAID
		,SUMMABLE_Ceded_LOSS_EXP_PAID_USD
		,SUMMABLE_Ceded_LAE
		,SUMMABLE_Ceded_LAE_USD
		,SUMMABLE_Ceded_CASH_LOSS_ADV_AMT
		,SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD
		,SUMMABLE_Ceded_CASH_LOSS_REFUND
		,SUMMABLE_Ceded_CASH_LOSS_REFUND_USD
		,SUMMABLE_Ceded_funds_released_losses
		,SUMMABLE_Ceded_funds_released_losses_USD
		,SUMMABLE_Ceded_reinstatement_premium
		,SUMMABLE_Ceded_reinstatement_premium_USD
		,SUMMABLE_Ceded_OS_LOSS
		,SUMMABLE_Ceded_OS_LOSS_EXP
		,SUMMABLE_Ceded_OS_LOSS_USD
		,SUMMABLE_Ceded_OS_LOSS_EXP_USD
		,[SOURCE]
		,MATCH_SOURCE_FLAG
		,AdjustmentType
		,actuariallob
		,T2_CODE
		,T7_CODE
		,T8_CODE
		,T9_CODE
		,InsurerCode
		,Unmatched_Fields
		,Claim_NBR
		,CatCode
		,solvency_II_regulatory_key
		,CEDED_CONTRACT_NBR
		,MBU
		,L01
		,L02
		,L03
		,L04
		,L05
		,L06
		,L07
		,L08
		,L09
		,L10
		,GD1
		,RPTCURR1
		,RPTCURR1_CD
		,RPTCURR2
		,RPTCURR2_CD
		,RPT_OFF_NAME
		,settl_RPTCURR1
		,settl_RPTCURR2
		,Summable_SETTL_LOSS_PAID
		,Summable_SETTL_LAE

        )

SELECT 
U.TREATY_NBR,	
U.UNDERWRITING_YEAR,	
U.CONTRACT_NBR,	
U.TIRS_ORIG_CURR_CD,	
U.settl_curr_cd,
U.TIRS_ORIG_CURR_NAME,	
U.lob_name,	
B.AccidentYear,	
U.aslob,	
U.CLMS_PROCSS_CLM_DEPT,	
U.ICP_CEDED_FLG,
U.TIRS_UW_ASSM_CEDED_NAME,	
B.reg_date,	
U.TIRS_CLM_CD,	
B.CAT_KEY,	
U.Summable_LOSS_PAID,	
U.SUMMABLE_LOSS_PAID_USD,	
U.SUMMABLE_LOSS_EXP_PAID,	
U.SUMMABLE_LOSS_EXP_PAID_USD,	
U.SUMMABLE_LAE,	
U.SUMMABLE_LAE_USD,	
U.SUMMABLE_CASH_LOSS_ADV_AMT,	
U.SUMMABLE_CASH_LOSS_ADV_AMT_USD,	
U.SUMMABLE_CASH_LOSS_REFUND,	
U.SUMMABLE_CASH_LOSS_REFUND_USD,	
--U.SUMMABLE_NO_CLM_RBT,	
--U.SUMMABLE_NO_CLM_RBT_USD,	
U.SUMMABLE_funds_released_losses,
U.SUMMABLE_funds_released_losses_USD,
U.SUMMABLE_reinstatement_premium,
U.SUMMABLE_reinstatement_premium_USD,
U.SUMMABLE_OS_LOSS,	
U.SUMMABLE_OS_LOSS_EXP,	
U.SUMMABLE_OS_LOSS_USD,	
U.SUMMABLE_OS_LOSS_EXP_USD,	
U.Summable_Ceded_LOSS_PAID,	
U.SUMMABLE_Ceded_LOSS_PAID_USD,	
U.SUMMABLE_Ceded_LOSS_EXP_PAID,	
U.SUMMABLE_Ceded_LOSS_EXP_PAID_USD,	
U.SUMMABLE_Ceded_LAE,	
U.SUMMABLE_Ceded_LAE_USD,	
U.SUMMABLE_Ceded_CASH_LOSS_ADV_AMT,	
U.SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD,	
U.SUMMABLE_Ceded_CASH_LOSS_REFUND,	
U.SUMMABLE_Ceded_CASH_LOSS_REFUND_USD,	
--U.SUMMABLE_Ceded_NO_CLM_RBT,	
--U.SUMMABLE_Ceded_NO_CLM_RBT_USD,	
U.SUMMABLE_Ceded_funds_released_losses,
U.SUMMABLE_Ceded_funds_released_losses_USD,
U.SUMMABLE_Ceded_reinstatement_premium,
U.SUMMABLE_Ceded_reinstatement_premium_USD,
U.SUMMABLE_Ceded_OS_LOSS,	
U.SUMMABLE_Ceded_OS_LOSS_EXP,	
U.SUMMABLE_Ceded_OS_LOSS_USD,	
U.SUMMABLE_Ceded_OS_LOSS_EXP_USD,	
U.Source,	
'' MATCH_SOURCE_FLAG,	
IIF( ISNULL(NULLIF(U.AdjustmentType,'N/A'),'')='','',ISNULL(NULLIF(U.AdjustmentType,'N/A'),'')+' -') COLLATE Latin1_General_CI_AI  +  B.AdjustmentType +' '+  FORMAT( B.reg_DATE, 'MM/yy', 'en-US' ) + ' Plus from '+FORMAT( U.reg_DATE, 'MM/yy', 'en-US' ) AS AdjustmentType,
U.actuariallob,
U.FINANCIAL_LOB,	
U.T7_CODE,	
U.T8_CODE,	
U.T9_CODE,	
U.InsurerCode,	
'' Unmatched_Fields,	
U.Claim_NBR,	
B.CatCode,	
--ID,	
U.solvency_II_regulatory_key,	
U.CEDED_CONTRACT_NBR,	
U.MBU,	
U.L01,	
U.L02,	
U.L03,	
B.L04,	
NULL as	L05,
U.L06,	
U.l07,
NULL as	L08,
NULL as	L09,
U.L10,	
U.GD1 +' ADJ' AS GD1,	
U.RPTCURR1,	
U.RPTCURR1_CD,	
U.RPTCURR2,	
U.RPTCURR2_CD,	
U.RPT_OFF_NAME,
u.SETTL_RPTCURR1,
U.SETTL_RPTCURR2,
U.Summable_SETTL_LOSS_PAID,
U.Summable_SETTL_LAE
 FROM  #B B
INNER JOIN #CLM_LOAD U  ON B.reg_DATE > U.reg_date AND B.tirs_clm_CD=U.tirs_clm_CD
WHERE U.AdjustmentType <> 'minus informational'
UNION ALL

SELECT 
U.TREATY_NBR,	
U.UNDERWRITING_YEAR,	
U.CONTRACT_NBR,	
U.TIRS_ORIG_CURR_CD,	
U.settl_curr_cd,
U.TIRS_ORIG_CURR_NAME,	
U.lob_name,	
B.priorAccidentYear,	
U.aslob,	
U.CLMS_PROCSS_CLM_DEPT,	
U.ICP_CEDED_FLG,
U.TIRS_UW_ASSM_CEDED_NAME,	
B.reg_date,	
U.TIRS_CLM_CD,	
B.priorCAT_KEY,	
-U.Summable_LOSS_PAID,	
-U.SUMMABLE_LOSS_PAID_USD,	
-U.SUMMABLE_LOSS_EXP_PAID,	
-U.SUMMABLE_LOSS_EXP_PAID_USD,	
-U.SUMMABLE_LAE,	
-U.SUMMABLE_LAE_USD,	
-U.SUMMABLE_CASH_LOSS_ADV_AMT,	
-U.SUMMABLE_CASH_LOSS_ADV_AMT_USD,	
-U.SUMMABLE_CASH_LOSS_REFUND,	
-U.SUMMABLE_CASH_LOSS_REFUND_USD,	
---U.SUMMABLE_NO_CLM_RBT,	
---U.SUMMABLE_NO_CLM_RBT_USD,	
-U.SUMMABLE_funds_released_losses,
-U.SUMMABLE_funds_released_losses_USD,
-U.SUMMABLE_reinstatement_premium,
-U.SUMMABLE_reinstatement_premium_USD,
-U.SUMMABLE_OS_LOSS,	
-U.SUMMABLE_OS_LOSS_EXP,	
-U.SUMMABLE_OS_LOSS_USD,	
-U.SUMMABLE_OS_LOSS_EXP_USD,	
-U.Summable_Ceded_LOSS_PAID,	
-U.SUMMABLE_Ceded_LOSS_PAID_USD,	
-U.SUMMABLE_Ceded_LOSS_EXP_PAID,	
-U.SUMMABLE_Ceded_LOSS_EXP_PAID_USD,	
-U.SUMMABLE_Ceded_LAE,	
-U.SUMMABLE_Ceded_LAE_USD,	
-U.SUMMABLE_Ceded_CASH_LOSS_ADV_AMT,	
-U.SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD,	
-U.SUMMABLE_Ceded_CASH_LOSS_REFUND,	
-U.SUMMABLE_Ceded_CASH_LOSS_REFUND_USD,	
---U.SUMMABLE_Ceded_NO_CLM_RBT,	
---U.SUMMABLE_Ceded_NO_CLM_RBT_USD,	
-U.SUMMABLE_Ceded_funds_released_losses,
-U.SUMMABLE_Ceded_funds_released_losses_USD,
-U.SUMMABLE_Ceded_reinstatement_premium,
-U.SUMMABLE_Ceded_reinstatement_premium_USD,
-U.SUMMABLE_Ceded_OS_LOSS,	
-U.SUMMABLE_Ceded_OS_LOSS_EXP,	
-U.SUMMABLE_Ceded_OS_LOSS_USD,	
-U.SUMMABLE_Ceded_OS_LOSS_EXP_USD,	
U.Source,	
'' AS MATCH_SOURCE_FLAG,	
IIF( ISNULL(NULLIF(U.AdjustmentType,'N/A'),'')='','',ISNULL(NULLIF(U.AdjustmentType,'N/A'),'')+' -') COLLATE Latin1_General_CI_AI  +  B.AdjustmentType +' '+  FORMAT( B.reg_DATE, 'MM/yy', 'en-US' ) + ' Minus from '+FORMAT( U.reg_DATE, 'MM/yy', 'en-US' ) AS AdjustmentType,
U.actuariallob,
U.FINANCIAL_LOB,	
U.T7_CODE,	
U.T8_CODE,	
U.T9_CODE,	
U.InsurerCode,	
'' AS Unmatched_Fields,	
U.Claim_NBR,	
B.priorCatCode,	
--ID,	
U.solvency_II_regulatory_key,	
U.CEDED_CONTRACT_NBR,	
U.MBU,	
U.L01,	
U.L02,	
U.L03,	
B.priorL04,	
NULL as	L05,
U.L06,	
U.L07,
NULL as	L08,
NULL as	L09,
U.L10,	
U.GD1 + ' ADJ' AS GD1,	
U.RPTCURR1,	
U.RPTCURR1_CD,	
U.RPTCURR2,	
U.RPTCURR2_CD,	
U.RPT_OFF_NAME,
u.SETTL_RPTCURR1,
U.SETTL_RPTCURR2,
-U.Summable_SETTL_LOSS_PAID,
-U.Summable_SETTL_LAE
 FROM  #B B
INNER JOIN #CLM_LOAD U  ON B.reg_DATE > U.reg_date AND B.tirs_clm_CD=U.tirs_clm_CD
WHERE U.AdjustmentType <> 'minus informational'


		CREATE clustered INDEX PIndex
		ON #TOPSIDES (CONTRACT_NBR, TIRS_ORIG_CURR_CD,settl_curr_cd, LOB_NAME,reg_date,AccidentYear,TIRS_CLM_CD,AdjustmentType,TIRS_UW_ASSM_CEDED_NAME);
	
		INSERT INTO #CLM_LOAD      ( TREATY_NBR,   UNDERWRITING_YEAR,   CONTRACT_NBR,   TIRS_ORIG_CURR_CD,   settl_curr_cd,	TIRS_ORIG_CURR_NAME,   lob_name,   AccidentYear,   aslob,   CLMS_PROCSS_CLM_DEPT, ICP_CEDED_FLG,   TIRS_UW_ASSM_CEDED_NAME,  reg_date,   TIRS_CLM_CD,   CAT_KEY,   Summable_LOSS_PAID,   SUMMABLE_LOSS_PAID_USD,   SUMMABLE_LOSS_EXP_PAID,   SUMMABLE_LOSS_EXP_PAID_USD,   SUMMABLE_LAE,   SUMMABLE_LAE_USD,   SUMMABLE_CASH_LOSS_ADV_AMT,   SUMMABLE_CASH_LOSS_ADV_AMT_USD,   SUMMABLE_CASH_LOSS_REFUND,   SUMMABLE_CASH_LOSS_REFUND_USD,  /* SUMMABLE_NO_CLM_RBT,   SUMMABLE_NO_CLM_RBT_USD,*/   SUMMABLE_funds_released_losses, SUMMABLE_funds_released_losses_USD,	SUMMABLE_reinstatement_premium, SUMMABLE_reinstatement_premium_USD,	SUMMABLE_OS_LOSS,   SUMMABLE_OS_LOSS_EXP,   SUMMABLE_OS_LOSS_USD,   SUMMABLE_OS_LOSS_EXP_USD,   Summable_Ceded_LOSS_PAID,   SUMMABLE_Ceded_LOSS_PAID_USD,   SUMMABLE_Ceded_LOSS_EXP_PAID,   SUMMABLE_Ceded_LOSS_EXP_PAID_USD,   SUMMABLE_Ceded_LAE,   SUMMABLE_Ceded_LAE_USD,   SUMMABLE_Ceded_CASH_LOSS_ADV_AMT,   SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD,   SUMMABLE_Ceded_CASH_LOSS_REFUND,   SUMMABLE_Ceded_CASH_LOSS_REFUND_USD,   /*SUMMABLE_Ceded_NO_CLM_RBT,   SUMMABLE_Ceded_NO_CLM_RBT_USD,*/   SUMMABLE_Ceded_funds_released_losses, SUMMABLE_Ceded_funds_released_losses_USD, SUMMABLE_Ceded_reinstatement_premium, SUMMABLE_Ceded_reinstatement_premium_USD,  SUMMABLE_Ceded_OS_LOSS,   SUMMABLE_Ceded_OS_LOSS_EXP,   SUMMABLE_Ceded_OS_LOSS_USD,   SUMMABLE_Ceded_OS_LOSS_EXP_USD,   Source,    AdjustmentType,   actuariallob,   FINANCIAL_LOB,   T7_CODE,   T8_CODE,   T9_CODE,   InsurerCode,  Claim_NBR,   CatCode,      solvency_II_regulatory_key,   CEDED_CONTRACT_NBR,   MBU,   L01,   L02,   L03,   L04,   L06, L07	,L10,   GD1,   RPTCURR1,   RPTCURR1_CD,   RPTCURR2,   RPTCURR2_CD,   RPT_OFF_NAME, SETTL_RPTCURR1, SETTL_RPTCURR2, Summable_SETTL_LOSS_PAID, Summable_SETTL_LAE) 
		SELECT			             TREATY_NBR,   UNDERWRITING_YEAR,   CONTRACT_NBR,   TIRS_ORIG_CURR_CD,   settl_curr_cd,	TIRS_ORIG_CURR_NAME,   lob_name,   AccidentYear,   aslob,   CLMS_PROCSS_CLM_DEPT, ICP_CEDED_FLG,  TIRS_UW_ASSM_CEDED_NAME,   reg_date,   TIRS_CLM_CD,   CAT_KEY,   Summable_LOSS_PAID,   SUMMABLE_LOSS_PAID_USD,   SUMMABLE_LOSS_EXP_PAID,   SUMMABLE_LOSS_EXP_PAID_USD,   SUMMABLE_LAE,   SUMMABLE_LAE_USD,   SUMMABLE_CASH_LOSS_ADV_AMT,   SUMMABLE_CASH_LOSS_ADV_AMT_USD,   SUMMABLE_CASH_LOSS_REFUND,   SUMMABLE_CASH_LOSS_REFUND_USD,  /* SUMMABLE_NO_CLM_RBT,   SUMMABLE_NO_CLM_RBT_USD,*/   SUMMABLE_funds_released_losses, SUMMABLE_funds_released_losses_USD,	SUMMABLE_reinstatement_premium, SUMMABLE_reinstatement_premium_USD,	SUMMABLE_OS_LOSS,   SUMMABLE_OS_LOSS_EXP,   SUMMABLE_OS_LOSS_USD,   SUMMABLE_OS_LOSS_EXP_USD,   Summable_Ceded_LOSS_PAID,   SUMMABLE_Ceded_LOSS_PAID_USD,   SUMMABLE_Ceded_LOSS_EXP_PAID,   SUMMABLE_Ceded_LOSS_EXP_PAID_USD,   SUMMABLE_Ceded_LAE,   SUMMABLE_Ceded_LAE_USD,   SUMMABLE_Ceded_CASH_LOSS_ADV_AMT,   SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD,   SUMMABLE_Ceded_CASH_LOSS_REFUND,   SUMMABLE_Ceded_CASH_LOSS_REFUND_USD,   /*SUMMABLE_Ceded_NO_CLM_RBT,   SUMMABLE_Ceded_NO_CLM_RBT_USD,*/   SUMMABLE_Ceded_funds_released_losses, SUMMABLE_Ceded_funds_released_losses_USD, SUMMABLE_Ceded_reinstatement_premium, SUMMABLE_Ceded_reinstatement_premium_USD,  SUMMABLE_Ceded_OS_LOSS,   SUMMABLE_Ceded_OS_LOSS_EXP,   SUMMABLE_Ceded_OS_LOSS_USD,   SUMMABLE_Ceded_OS_LOSS_EXP_USD,   Source,    AdjustmentType,   actuariallob,   FINANCIAL_LOB,   T7_CODE,   T8_CODE,   T9_CODE,   InsurerCode,  Claim_NBR,   CatCode,      solvency_II_regulatory_key,   CEDED_CONTRACT_NBR,   MBU,   L01,   L02,   L03,   L04,   L06, L07	,L10,   GD1,   RPTCURR1,   RPTCURR1_CD,   RPTCURR2,   RPTCURR2_CD,   RPT_OFC_NM, SETTL_RPTCURR1, SETTL_RPTCURR2, Summable_SETTL_LOSS_PAID, Summable_SETTL_LAE
		FROM EDW_PREPROD..RS_TIRS_CLAIMS_TOPSIDE;

		
		INSERT INTO #CLM_LOAD      ( TREATY_NBR,   UNDERWRITING_YEAR,   CONTRACT_NBR,   TIRS_ORIG_CURR_CD,   settl_curr_cd,	TIRS_ORIG_CURR_NAME,   lob_name,   AccidentYear,   aslob,   CLMS_PROCSS_CLM_DEPT, ICP_CEDED_FLG,  TIRS_UW_ASSM_CEDED_NAME,   reg_date,   TIRS_CLM_CD,   CAT_KEY,   Summable_LOSS_PAID,   SUMMABLE_LOSS_PAID_USD,   SUMMABLE_LOSS_EXP_PAID,   SUMMABLE_LOSS_EXP_PAID_USD,   SUMMABLE_LAE,   SUMMABLE_LAE_USD,   SUMMABLE_CASH_LOSS_ADV_AMT,   SUMMABLE_CASH_LOSS_ADV_AMT_USD,   SUMMABLE_CASH_LOSS_REFUND,   SUMMABLE_CASH_LOSS_REFUND_USD,  /*SUMMABLE_NO_CLM_RBT,   SUMMABLE_NO_CLM_RBT_USD,*/   SUMMABLE_funds_released_losses, SUMMABLE_funds_released_losses_USD,	SUMMABLE_reinstatement_premium, SUMMABLE_reinstatement_premium_USD,	SUMMABLE_OS_LOSS,   SUMMABLE_OS_LOSS_EXP,   SUMMABLE_OS_LOSS_USD,   SUMMABLE_OS_LOSS_EXP_USD,   Summable_Ceded_LOSS_PAID,   SUMMABLE_Ceded_LOSS_PAID_USD,   SUMMABLE_Ceded_LOSS_EXP_PAID,   SUMMABLE_Ceded_LOSS_EXP_PAID_USD,   SUMMABLE_Ceded_LAE,   SUMMABLE_Ceded_LAE_USD,   SUMMABLE_Ceded_CASH_LOSS_ADV_AMT,   SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD,   SUMMABLE_Ceded_CASH_LOSS_REFUND,   SUMMABLE_Ceded_CASH_LOSS_REFUND_USD,   /* SUMMABLE_Ceded_NO_CLM_RBT,   SUMMABLE_Ceded_NO_CLM_RBT_USD,*/   SUMMABLE_Ceded_funds_released_losses, SUMMABLE_Ceded_funds_released_losses_USD, SUMMABLE_Ceded_reinstatement_premium, SUMMABLE_Ceded_reinstatement_premium_USD,  SUMMABLE_Ceded_OS_LOSS,   SUMMABLE_Ceded_OS_LOSS_EXP,   SUMMABLE_Ceded_OS_LOSS_USD,   SUMMABLE_Ceded_OS_LOSS_EXP_USD,   Source,    AdjustmentType,   actuariallob,   FINANCIAL_LOB,   T7_CODE,   T8_CODE,   T9_CODE,   InsurerCode,  Claim_NBR,   CatCode,      solvency_II_regulatory_key,   CEDED_CONTRACT_NBR,   MBU,   L01,   L02,   L03,   L04,   L06,   L07,   L10,   GD1,   RPTCURR1,   RPTCURR1_CD,   RPTCURR2,   RPTCURR2_CD,   RPT_OFF_NAME, SETTL_RPTCURR1, SETTL_RPTCURR2, Summable_SETTL_LOSS_PAID, Summable_SETTL_LAE) 
		SELECT			             TREATY_NBR,   UNDERWRITING_YEAR,   CONTRACT_NBR,   TIRS_ORIG_CURR_CD,   settl_curr_cd,	TIRS_ORIG_CURR_NAME,   lob_name,   AccidentYear,   aslob,   CLMS_PROCSS_CLM_DEPT, ICP_CEDED_FLG,  TIRS_UW_ASSM_CEDED_NAME,   reg_date,   TIRS_CLM_CD,   CAT_KEY,   Summable_LOSS_PAID,   SUMMABLE_LOSS_PAID_USD,   SUMMABLE_LOSS_EXP_PAID,   SUMMABLE_LOSS_EXP_PAID_USD,   SUMMABLE_LAE,   SUMMABLE_LAE_USD,   SUMMABLE_CASH_LOSS_ADV_AMT,   SUMMABLE_CASH_LOSS_ADV_AMT_USD,   SUMMABLE_CASH_LOSS_REFUND,   SUMMABLE_CASH_LOSS_REFUND_USD,  /*SUMMABLE_NO_CLM_RBT,   SUMMABLE_NO_CLM_RBT_USD,*/   SUMMABLE_funds_released_losses, SUMMABLE_funds_released_losses_USD,	SUMMABLE_reinstatement_premium, SUMMABLE_reinstatement_premium_USD,	SUMMABLE_OS_LOSS,   SUMMABLE_OS_LOSS_EXP,   SUMMABLE_OS_LOSS_USD,   SUMMABLE_OS_LOSS_EXP_USD,   Summable_Ceded_LOSS_PAID,   SUMMABLE_Ceded_LOSS_PAID_USD,   SUMMABLE_Ceded_LOSS_EXP_PAID,   SUMMABLE_Ceded_LOSS_EXP_PAID_USD,   SUMMABLE_Ceded_LAE,   SUMMABLE_Ceded_LAE_USD,   SUMMABLE_Ceded_CASH_LOSS_ADV_AMT,   SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD,   SUMMABLE_Ceded_CASH_LOSS_REFUND,   SUMMABLE_Ceded_CASH_LOSS_REFUND_USD,   /* SUMMABLE_Ceded_NO_CLM_RBT,   SUMMABLE_Ceded_NO_CLM_RBT_USD, */  SUMMABLE_Ceded_funds_released_losses, SUMMABLE_Ceded_funds_released_losses_USD, SUMMABLE_Ceded_reinstatement_premium, SUMMABLE_Ceded_reinstatement_premium_USD,  SUMMABLE_Ceded_OS_LOSS,   SUMMABLE_Ceded_OS_LOSS_EXP,   SUMMABLE_Ceded_OS_LOSS_USD,   SUMMABLE_Ceded_OS_LOSS_EXP_USD,   Source,    AdjustmentType,   actuariallob,   T2_CODE,		 T7_CODE,   T8_CODE,   T9_CODE,   InsurerCode,  Claim_NBR,   CatCode,      solvency_II_regulatory_key,   CEDED_CONTRACT_NBR,   MBU,   L01,   L02,   L03,   L04,   L06,   L07,   L10,   GD1,   RPTCURR1,   RPTCURR1_CD,   RPTCURR2,   RPTCURR2_CD,   RPT_OFF_NAME, SETTL_RPTCURR1, SETTL_RPTCURR2, Summable_SETTL_LOSS_PAID, Summable_SETTL_LAE
		FROM #TOPSIDES;

		

		CREATE clustered INDEX PIndex
		ON #CLM_LOAD (CONTRACT_NBR, TIRS_ORIG_CURR_CD,settl_curr_cd, LOB_NAME,AccidentYear,reg_date,TIRS_CLM_CD,AdjustmentType);

		-- data cleanup
		update #CLM_LOAD
		SET FINANCIAL_LOB='INRI', l03='RPR0102'
		WHERE CONTRACT_NBR='151832013'
		AND reg_date <'3/1/2014'
		AND AdjustmentType <> 'topside plus'
		and (FINANCIAL_LOB <> 'INRI' OR l03 <>'RPR0102')

		--- REMOVE CAT CODES and l04 catcode for non required (actuarial rule)
		UPDATE #CLM_LOAD SET CatCode='', l04=C.AccidentYear FROM #CLM_LOAD C 
		WHERE	(NOT(  actuarialLOB  like '%Property%'
			OR actuarialLOB  like	'%Marine & Aviation%'
			OR actuarialLOB  like	'%Specialty%'
			OR actuarialLOB  like	'%A&H%'
			OR actuarialLOB  like  'IPC Re'
		 ) or C.CLAIM_NBR  in (SELECT CLAIM_NBR FROM EDW_STAGING..[TIRS_Claim_Exceptions]))
		AND (l04 <> C.AccidentYear OR CatCode <>'')


		--UPDATE ACCIDENT YEAR WITH OVERRIDES

		--DELETE FROM #CLM_LOAD WHERE CONTRACT_NBR IN ( SELECT CONTRACT_NBR FROM  EDW_PREPROD..[RS_TIRS_AccidentYear_OverRide])
		--AND adjustmenttype IN ('minus informational','plus informational')


		--SELECT CAT_KEY,CatCode FROM
		--#CLM_LOAD WHERE CONTRACT_NBR IN ( SELECT CONTRACT_NBR FROM  EDW_PREPROD..[RS_TIRS_AccidentYear_OverRide])
		--AND adjustmenttype IN ('minus informational','plus informational')


		UPDATE #CLM_LOAD SET AccidentYear= O.accidentyear, l04=D.L4
		FROM #CLM_LOAD C INNER JOIN 
		EDW_PREPROD..[RS_TIRS_AccidentYear_OverRide] O ON C.CONTRACT_NBR=O.contract_NBR
		OUTER APPLY (SELECT TOP 1 * FROM DM_DataStandard..L4Mapping D WHERE 1=1
			AND ISNULL(NULLIF(CAST( D.AccidentYear		AS VARCHAR(100)),'%') ,ISNULL(O.accidentyear COLLATE DATABASE_DEFAULT,''))			 = ISNULL(O.accidentyear COLLATE DATABASE_DEFAULT,'')
			AND ISNULL(NULLIF(CAST( D.CAT_KEY		AS VARCHAR(100)),'%') ,ISNULL(C.CAT_KEY COLLATE DATABASE_DEFAULT,''))			 = ISNULL(c.CAT_KEY COLLATE DATABASE_DEFAULT,'')
			AND ISNULL(NULLIF(CAST( D.Source_System		AS VARCHAR(100)),'%') ,ISNULL(C.Source COLLATE DATABASE_DEFAULT,''))			 = ISNULL(c.Source COLLATE DATABASE_DEFAULT,'')
			ORDER BY D.Priority_Key desc
			) D
 		WHERE  O.AccidentYear <> C.AccidentYear OR C.l04<> D.L4

	
		SELECT 
		TREATY_NBR,	UNDERWRITING_YEAR,	Ceded_CONTRACT_NBR,	C.CONTRACT_NBR,	TIRS_ORIG_CURR_CD,	SETTL_CURR_CD,	TIRS_ORIG_CURR_NAME,	lob_name,	O.AccidentYear,	aslob,	TIRS_UW_ASSM_CEDED_NAME,	reg_date,	Claim_NBR,	TIRS_CLM_CD,	CatCode,	CAT_KEY,	solvency_II_regulatory_key,	CLAIMLOSSDATE,	SUM(Summable_LOSS_PAID)Summable_LOSS_PAID,	SUM(SUMMABLE_LOSS_PAID_USD)SUMMABLE_LOSS_PAID_USD,	SUM(SUMMABLE_LOSS_EXP_PAID)SUMMABLE_LOSS_EXP_PAID,	SUM(SUMMABLE_LOSS_EXP_PAID_USD)SUMMABLE_LOSS_EXP_PAID_USD,SUM(SUMMABLE_LAE)SUMMABLE_LAE,	SUM(SUMMABLE_LAE_USD) SUMMABLE_LAE_USD,	SUM(SUMMABLE_CASH_LOSS_ADV_AMT)SUMMABLE_CASH_LOSS_ADV_AMT,	SUM(SUMMABLE_CASH_LOSS_ADV_AMT_USD)SUMMABLE_CASH_LOSS_ADV_AMT_USD,	SUM(SUMMABLE_CASH_LOSS_REFUND) SUMMABLE_CASH_LOSS_REFUND,	SUM(SUMMABLE_CASH_LOSS_REFUND_USD)SUMMABLE_CASH_LOSS_REFUND_USD,	SUM(SUMMABLE_funds_released_losses) SUMMABLE_funds_released_losses,	SUM(SUMMABLE_funds_released_losses_USD) SUMMABLE_funds_released_losses_USD, 	SUM(SUMMABLE_reinstatement_premium) SUMMABLE_reinstatement_premium,	SUM(SUMMABLE_reinstatement_premium_USD) SUMMABLE_reinstatement_premium_USD,  SUM(SUMMABLE_OS_LOSS)SUMMABLE_OS_LOSS,	SUM(SUMMABLE_OS_LOSS_EXP)SUMMABLE_OS_LOSS_EXP,	SUM(SUMMABLE_OS_LOSS_USD)SUMMABLE_OS_LOSS_USD,	SUM(SUMMABLE_OS_LOSS_EXP_USD)SUMMABLE_OS_LOSS_EXP_USD,	SUM(Summable_Ceded_LOSS_PAID) Summable_Ceded_LOSS_PAID,	SUM(SUMMABLE_Ceded_LOSS_PAID_USD) SUMMABLE_Ceded_LOSS_PAID_USD,	SUM(SUMMABLE_Ceded_LOSS_EXP_PAID)SUMMABLE_Ceded_LOSS_EXP_PAID,	SUM(SUMMABLE_Ceded_LOSS_EXP_PAID_USD)SUMMABLE_Ceded_LOSS_EXP_PAID_USD,	SUM(SUMMABLE_Ceded_LAE)SUMMABLE_Ceded_LAE,	SUM(SUMMABLE_Ceded_LAE_USD)SUMMABLE_Ceded_LAE_USD,	SUM(SUMMABLE_Ceded_CASH_LOSS_ADV_AMT)SUMMABLE_Ceded_CASH_LOSS_ADV_AMT,	SUM(SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD)SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD,	SUM(SUMMABLE_Ceded_CASH_LOSS_REFUND)SUMMABLE_Ceded_CASH_LOSS_REFUND,	SUM(SUMMABLE_Ceded_CASH_LOSS_REFUND_USD)SUMMABLE_Ceded_CASH_LOSS_REFUND_USD,	SUM(SUMMABLE_Ceded_funds_released_losses) SUMMABLE_Ceded_funds_released_losses,	SUM(SUMMABLE_Ceded_funds_released_losses_USD) SUMMABLE_Ceded_funds_released_losses_USD, SUM(SUMMABLE_Ceded_reinstatement_premium) SUMMABLE_Ceded_reinstatement_premium,	SUM(SUMMABLE_Ceded_reinstatement_premium_USD) SUMMABLE_Ceded_reinstatement_premium_USD,	 SUM(SUMMABLE_Ceded_OS_LOSS)SUMMABLE_Ceded_OS_LOSS,	SUM(SUMMABLE_Ceded_OS_LOSS_EXP)SUMMABLE_Ceded_OS_LOSS_EXP,	SUM(SUMMABLE_Ceded_OS_LOSS_USD) SUMMABLE_Ceded_OS_LOSS_USD,	SUM(SUMMABLE_Ceded_OS_LOSS_EXP_USD)SUMMABLE_Ceded_OS_LOSS_EXP_USD,	Source,	AdjustmentType,	financial_lob,	T7_CODE,	T8_code,	T9_CODE,	insurercode,	CLMS_PROCSS_CLM_DEPT,	ICP_CEDED_FLG,	RPT_OFF_NAME,	ActuarialLob,	MBU,	L01,	L02,	L03,	L04,	L06, L07,	L10,	GD1,	RPTCURR1_CD,	RPTCURR2_CD,	RPTCURR1,	RPTCURR2,	SETTL_RPTCURR1,	SETTL_RPTCURR2,	SUM(Summable_SETTL_LOSS_PAID)Summable_SETTL_LOSS_PAID,	SUM(Summable_SETTL_LAE)Summable_SETTL_LAE
		INTO #OVERRIDE
		FROM #CLM_LOAD C INNER JOIN 
		EDW_PREPROD..[RS_TIRS_AccidentYear_OverRide] O ON C.CONTRACT_NBR=O.contract_NBR
		GROUP BY TREATY_NBR,	UNDERWRITING_YEAR,	Ceded_CONTRACT_NBR,	C.CONTRACT_NBR,	TIRS_ORIG_CURR_CD,	SETTL_CURR_CD,	TIRS_ORIG_CURR_NAME,	lob_name,	O.AccidentYear,	aslob,	TIRS_UW_ASSM_CEDED_NAME,	reg_date,	Claim_NBR,	TIRS_CLM_CD,	CatCode,	CAT_KEY,	solvency_II_regulatory_key,	CLAIMLOSSDATE,	Source,	AdjustmentType,	financial_lob,	T7_CODE,	T8_code,	T9_CODE,	insurercode,	CLMS_PROCSS_CLM_DEPT,	ICP_CEDED_FLG,	RPT_OFF_NAME,	ActuarialLob,	MBU,	L01,	L02,	L03,	L04,	L06, L07,	L10,	GD1,	RPTCURR1_CD,	RPTCURR2_CD,	RPTCURR1,	RPTCURR2,	SETTL_RPTCURR1,	SETTL_RPTCURR2
		
		DELETE FROM  #CLM_LOAD WHERE CONTRACT_NBR IN ( SELECT CONTRACT_NBR FROM  EDW_PREPROD..[RS_TIRS_AccidentYear_OverRide])

		INSERT INTO #CLM_LOAD(
			   TREATY_NBR,	UNDERWRITING_YEAR,	Ceded_CONTRACT_NBR,	CONTRACT_NBR,	TIRS_ORIG_CURR_CD,	SETTL_CURR_CD,	TIRS_ORIG_CURR_NAME,	lob_name,	AccidentYear,	aslob,	TIRS_UW_ASSM_CEDED_NAME,	reg_date,	Claim_NBR,	TIRS_CLM_CD,	CatCode,	CAT_KEY,	solvency_II_regulatory_key,	CLAIMLOSSDATE,	Summable_LOSS_PAID,	SUMMABLE_LOSS_PAID_USD,	SUMMABLE_LOSS_EXP_PAID,	SUMMABLE_LOSS_EXP_PAID_USD,	SUMMABLE_LAE,	SUMMABLE_LAE_USD,	SUMMABLE_CASH_LOSS_ADV_AMT,	SUMMABLE_CASH_LOSS_ADV_AMT_USD,	SUMMABLE_CASH_LOSS_REFUND,	SUMMABLE_CASH_LOSS_REFUND_USD,	SUMMABLE_funds_released_losses,	SUMMABLE_funds_released_losses_USD, SUMMABLE_reinstatement_premium,	SUMMABLE_reinstatement_premium_USD, SUMMABLE_OS_LOSS,	SUMMABLE_OS_LOSS_EXP,	SUMMABLE_OS_LOSS_USD,	SUMMABLE_OS_LOSS_EXP_USD,	Summable_Ceded_LOSS_PAID,	SUMMABLE_Ceded_LOSS_PAID_USD,	SUMMABLE_Ceded_LOSS_EXP_PAID,	SUMMABLE_Ceded_LOSS_EXP_PAID_USD,	SUMMABLE_Ceded_LAE,	SUMMABLE_Ceded_LAE_USD,	SUMMABLE_Ceded_CASH_LOSS_ADV_AMT,	SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD,	SUMMABLE_Ceded_CASH_LOSS_REFUND,	SUMMABLE_Ceded_CASH_LOSS_REFUND_USD,	SUMMABLE_Ceded_funds_released_losses,	SUMMABLE_Ceded_funds_released_losses_USD,	SUMMABLE_Ceded_reinstatement_premium,	SUMMABLE_Ceded_reinstatement_premium_USD,  SUMMABLE_Ceded_OS_LOSS,	SUMMABLE_Ceded_OS_LOSS_EXP,	SUMMABLE_Ceded_OS_LOSS_USD,	SUMMABLE_Ceded_OS_LOSS_EXP_USD,	Source,	AdjustmentType,	financial_lob,	T7_CODE,	T8_code,	T9_CODE,	insurercode,	CLMS_PROCSS_CLM_DEPT,	ICP_CEDED_FLG,	RPT_OFF_NAME,	ActuarialLob,	MBU,	L01,	L02,	L03,	L04,	L06,  L07,	L10,	GD1,	RPTCURR1_CD,	RPTCURR2_CD,	RPTCURR1,	RPTCURR2,	SETTL_RPTCURR1,	SETTL_RPTCURR2,	Summable_SETTL_LOSS_PAID,	Summable_SETTL_LAE
		)

		SELECT TREATY_NBR,	UNDERWRITING_YEAR,	Ceded_CONTRACT_NBR,	CONTRACT_NBR,	TIRS_ORIG_CURR_CD,	SETTL_CURR_CD,	TIRS_ORIG_CURR_NAME,	lob_name,	AccidentYear,	aslob,	TIRS_UW_ASSM_CEDED_NAME,	reg_date,	Claim_NBR,	TIRS_CLM_CD,	CatCode,	CAT_KEY,	solvency_II_regulatory_key,	CLAIMLOSSDATE,	Summable_LOSS_PAID,	SUMMABLE_LOSS_PAID_USD,	SUMMABLE_LOSS_EXP_PAID,	SUMMABLE_LOSS_EXP_PAID_USD,	SUMMABLE_LAE,	SUMMABLE_LAE_USD,	SUMMABLE_CASH_LOSS_ADV_AMT,	SUMMABLE_CASH_LOSS_ADV_AMT_USD,	SUMMABLE_CASH_LOSS_REFUND,	SUMMABLE_CASH_LOSS_REFUND_USD,	SUMMABLE_funds_released_losses,	SUMMABLE_funds_released_losses_USD,	SUMMABLE_reinstatement_premium,	SUMMABLE_reinstatement_premium_USD, SUMMABLE_OS_LOSS,	SUMMABLE_OS_LOSS_EXP,	SUMMABLE_OS_LOSS_USD,	SUMMABLE_OS_LOSS_EXP_USD,	Summable_Ceded_LOSS_PAID,	SUMMABLE_Ceded_LOSS_PAID_USD,	SUMMABLE_Ceded_LOSS_EXP_PAID,	SUMMABLE_Ceded_LOSS_EXP_PAID_USD,	SUMMABLE_Ceded_LAE,	SUMMABLE_Ceded_LAE_USD,	SUMMABLE_Ceded_CASH_LOSS_ADV_AMT,	SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD,	SUMMABLE_Ceded_CASH_LOSS_REFUND,	SUMMABLE_Ceded_CASH_LOSS_REFUND_USD,	SUMMABLE_Ceded_funds_released_losses,	SUMMABLE_Ceded_funds_released_losses_USD,	SUMMABLE_Ceded_reinstatement_premium,	SUMMABLE_Ceded_reinstatement_premium_USD,  SUMMABLE_Ceded_OS_LOSS,	SUMMABLE_Ceded_OS_LOSS_EXP,	SUMMABLE_Ceded_OS_LOSS_USD,	SUMMABLE_Ceded_OS_LOSS_EXP_USD,	Source,	AdjustmentType,	financial_lob,	T7_CODE,	T8_code,	T9_CODE,	insurercode,	CLMS_PROCSS_CLM_DEPT,	ICP_CEDED_FLG,	RPT_OFF_NAME,	ActuarialLob,	MBU,	L01,	L02,	L03,	L04,	L06,  L07,	L10,	GD1,	RPTCURR1_CD,	RPTCURR2_CD,	RPTCURR1,	RPTCURR2,	SETTL_RPTCURR1,	SETTL_RPTCURR2,	Summable_SETTL_LOSS_PAID,	Summable_SETTL_LAE
		FROM #OVERRIDE 
		
		DROP TABLE #OVERRIDE
		-------------------

		--update accident year by claim_NBR (specific overrides)
		UPDATE #CLM_LOAD SET AccidentYear=E.AccidentYear, L04=E.AccidentYear FROM #CLM_LOAD C INNER JOIN EDW_Staging..TIRS_AccidentYear_Exceptions E ON C.Claim_NBR=E.Claim_NBR
		AND C.AccidentYear<>E.AccidentYear
	
		

		--Reset fields to compare older Reg Dates
		UPDATE EDW_PREPROD.[dbo].[RS_TIRS_CLAIMS_OLD] set [MATCH_SOURCE_FLAG]=1, [unmatched_fields]=''
		,Daily_Movement_LOSS_PAID=0
		,Daily_Movement_LAE=0
		,Daily_Movement_CASH_LOSS_ADV_AMT=0
		,Daily_Movement_CASH_LOSS_REFUND=0
		,Daily_Movement_OS_LOSS=0
		,Daily_Movement_OS_LOSS_EXP=0
		,Daily_Movement_LOSS_PAID_USD=0
		,Daily_Movement_LAE_USD=0
		,Daily_Movement_CASH_LOSS_ADV_AMT_USD=0
		,Daily_Movement_CASH_LOSS_REFUND_USD=0
		,Daily_Movement_OS_LOSS_USD=0
		,Daily_Movement_OS_LOSS_EXP_USD=0
		
				
		UPDATE #CLM_LOAD SET AccidentYear=UNDERWRITING_YEAR WHERE AccidentYear IS NULL
        UPDATE #CLM_LOAD SET l04=AccidentYear WHERE l04 IS NULL
       
		

		MERGE  EDW_PREPROD.[dbo].[RS_TIRS_CLAIMS_OLD] as T
		using #CLM_LOAD as S
		on (
		T.contract_NBR		=	S.contract_NBR and 
		T.TIRS_ORIG_CURR_CD =	S.TIRS_ORIG_CURR_CD AND
		T.settl_curr_cd		=	S.settl_curr_cd  collate database_default  AND
		T.lob_name			=	S.lob_name and
		T.reg_date			=	S.reg_date and 
		T.AccidentYear		=	S.AccidentYear and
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
			OR  isnull(T.[TIRS_ORIG_CURR_NAME],'')					<> isnull(S.[TIRS_ORIG_CURR_NAME],'')
			--OR	isnull(T.AccidentYear,'')							<> isnull(S.AccidentYear,'')
			OR	isnull(T.solvency_II_regulatory_key,0)				<> isnull(S.solvency_II_regulatory_key,0)	
			OR	ISNULL(T.RPT_OFC_NM,'')								<> ISNULL(S.RPT_OFF_NAME,'')
			OR  ISNULL(T.actuariallob,'')							<> ISNULL(S.actuariallob,'')	
			OR	isnull(T.[MBU],'')									<> isnull(S.[MBU],'')	
			OR	isnull(T.[L01],'')									<> isnull(S.[L01],'')	
			OR	isnull(T.[L02],'')									<> isnull(S.[L02],'')	
			OR	isnull(T.[L03],'')									<> isnull(S.[L03],'')	
			OR	isnull(T.[L04],'')									<> isnull(S.[L04],'')		
			OR	isnull(T.[L06],'')									<> isnull(S.[L06],'')
			OR	isnull(T.[L07],'')									<> isnull(S.[L07],'')			
			OR	isnull(T.[L10],'')									<> isnull(S.[L10],'')		
			OR	isnull(T.[GD1],'')									<> isnull(S.[GD1],'')		
			OR	isnull(T.[RPTCURR1_CD],'')							<> isnull(S.[RPTCURR1_CD],'')	
			OR	isnull(T.[RPTCURR2_CD],'')							<> isnull(S.[RPTCURR2_CD],'')	
			OR  isnull( CAST(T.RPTCURR1  AS numeric(9,6)),0)		<> isnull( CAST(S.RPTCURR1  AS numeric(9,6)),0)	
			OR  isnull( CAST(T.RPTCURR2  AS numeric(9,6)),0)		<> isnull( CAST(S.RPTCURR2  AS numeric(9,6)),0)	
			OR  isnull( CAST(T.settl_RPTCURR1  AS numeric(9,6)),0)		<> isnull( CAST(S.settl_RPTCURR1  AS numeric(9,6)),0)	
			OR  isnull( CAST(T.settl_RPTCURR2  AS numeric(9,6)),0)		<> isnull( CAST(S.settl_RPTCURR2  AS numeric(9,6)),0)
			
			OR  isnull(T.Summable_SETTL_LOSS_PAID,0)				<> isnull(S.Summable_SETTL_LOSS_PAID,0)		
			OR  isnull(T.Summable_SETTL_LAE,0)						<> isnull(S.Summable_SETTL_LAE,0)	

			OR  isnull(T.[CLMS_PROCSS_CLM_DEPT],'')					<> isnull(S.[CLMS_PROCSS_CLM_DEPT] ,'')	
			OR  isnull(T.ICP_CEDED_FLG,'')							<> isnull(S.ICP_CEDED_FLG ,'')	
			--OR  isnull(T.[TIRS_UW_ASSM_CEDED_NAME],'')			<> isnull(S.[TIRS_UW_ASSM_CEDED_NAME],'')	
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
			--OR  isnull(T.[SUMMABLE_NO_CLM_RBT],0)					<> isnull(S.[SUMMABLE_NO_CLM_RBT],0)
			--OR  isnull(T.[SUMMABLE_NO_CLM_RBT_USD],0)				<> isnull(S.[SUMMABLE_NO_CLM_RBT_USD],0)	
			OR  isnull(T.[SUMMABLE_funds_released_losses],0)		<> isnull(S.[SUMMABLE_funds_released_losses],0)	
			OR  isnull(T.[SUMMABLE_funds_released_losses_USD],0)	<> isnull(S.[SUMMABLE_funds_released_losses_USD],0)	
			OR  isnull(T.[SUMMABLE_reinstatement_premium],0)		<> isnull(S.[SUMMABLE_reinstatement_premium],0)	
			OR  isnull(T.[SUMMABLE_reinstatement_premium_USD],0)	<> isnull(S.[SUMMABLE_reinstatement_premium_USD],0)	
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
			--OR  isnull(T.[SUMMABLE_Ceded_NO_CLM_RBT],0) 			<> isnull(S.[SUMMABLE_Ceded_NO_CLM_RBT],0) 	
			--OR  isnull(T.[SUMMABLE_Ceded_NO_CLM_RBT_USD],0)			<> isnull(S.[SUMMABLE_Ceded_NO_CLM_RBT_USD],0)
			OR  isnull(T.[SUMMABLE_Ceded_funds_released_losses],0)	<> isnull(S.[SUMMABLE_Ceded_funds_released_losses],0)	
			OR  isnull(T.[SUMMABLE_Ceded_funds_released_losses_USD],0)	<> isnull(S.[SUMMABLE_Ceded_funds_released_losses_USD],0)
			OR  isnull(T.[SUMMABLE_Ceded_reinstatement_premium],0)	<> isnull(S.[SUMMABLE_Ceded_reinstatement_premium],0)	
			OR  isnull(T.[SUMMABLE_Ceded_reinstatement_premium_USD],0)	<> isnull(S.[SUMMABLE_Ceded_reinstatement_premium_USD],0)
			
			OR  isnull(T.[SUMMABLE_Ceded_OS_LOSS],0)  				<> isnull(S.[SUMMABLE_Ceded_OS_LOSS],0)
			OR  isnull(T.[SUMMABLE_Ceded_OS_LOSS_EXP],0)	 		<> isnull(S.[SUMMABLE_Ceded_OS_LOSS_EXP],0) 
			OR  isnull(T.[SUMMABLE_Ceded_OS_LOSS_USD],0)			<> isnull(S.[SUMMABLE_Ceded_OS_LOSS_USD],0)
			OR  isnull(T.[SUMMABLE_Ceded_OS_LOSS_EXP_USD],0)		<> isnull(S.[SUMMABLE_Ceded_OS_LOSS_EXP_USD],0)
		)
		THEN 
		UPDATE  SET 
				
				
				 --T.[aslob]									= case when   S.reg_Date = @CURRENT_REG_DATE	then S.[aslob]								else T.[aslob] end
				 T.aslob									=	S.[aslob]	--replaced by L10
				,T.ceded_contract_NBR						= case when   S.reg_Date = @CURRENT_REG_DATE	then S.ceded_contract_NBR					else T.ceded_contract_NBR end
				,T.Financial_LOB							= case when  S.reg_Date = @CURRENT_REG_DATE		then S.Financial_LOB						else T.Financial_LOB END
             	,T.t7_code									= case when  S.reg_Date = @CURRENT_REG_DATE		then S.t7_code								else T.t7_code end
				,T.t8_code									= case when  S.reg_Date = @CURRENT_REG_DATE		then S.t8_code								else T.t8_code end
				,T.t9_code									= case when  S.reg_Date = @CURRENT_REG_DATE		then S.t9_code								else T.t9_code end								
				,T.InsurerCode								= case when  S.reg_Date = @CURRENT_REG_DATE		then S.InsurerCode							else T.InsurerCode end	
				,T.[TIRS_ORIG_CURR_NAME]					= case when  S.reg_Date = @CURRENT_REG_DATE		then S.[TIRS_ORIG_CURR_NAME]				else T.[TIRS_ORIG_CURR_NAME] end	
				,T.actuarialLOB								=  case when S.reg_Date = @CURRENT_REG_DATE		then S.actuarialLOB							ELSE T.actuarialLOB end
				,T.RPT_OFC_NM								= case when  S.reg_Date = @CURRENT_REG_DATE		THEN S.RPT_OFF_NAME							else T.RPT_OFC_NM end	

				,T.[MBU]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[MBU]						else T.[MBU] end				
				,T.[L01]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L01]						else T.[L01] end				
				,T.[L02]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L02]						else T.[L02] end				
				,T.[L03]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L03]						else T.[L03] end				
				,T.[L04]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L04]						else T.[L04] end
				
				,T.[L06]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L06]						else T.[L06] end				
				,T.[L07]												=  S.l07

				,T.[L10]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[L10]						else T.[L10] end				
				,T.[GD1]												= case when  S.reg_Date = @CURRENT_REG_DATE then S.[GD1]						else T.[GD1] end				
				,T.[RPTCURR1_CD]										= case when  S.reg_Date = @CURRENT_REG_DATE then S.[RPTCURR1_CD]				else T.[RPTCURR1_CD] end				
				,T.[RPTCURR2_CD]										= case when  S.reg_Date = @CURRENT_REG_DATE then S.[RPTCURR2_CD]				else T.[RPTCURR2_CD] end			
					
				,T.RPTCURR1												= case when  S.reg_Date = @CURRENT_REG_DATE then S.RPTCURR1						else T.RPTCURR1 end		
				,T.RPTCURR2												= case when  S.reg_Date = @CURRENT_REG_DATE then S.RPTCURR2						else T.RPTCURR2 end									
				,T.SETTL_RPTCURR1										= case when  S.reg_Date = @CURRENT_REG_DATE then S.SETTL_RPTCURR1				else T.SETTL_RPTCURR1 end						
				,T.SETTL_RPTCURR2										= case when  S.reg_Date = @CURRENT_REG_DATE then S.SETTL_RPTCURR2				else T.SETTL_RPTCURR2 end							
	
				,T.Summable_SETTL_LOSS_PAID								= case when  S.reg_Date = @CURRENT_REG_DATE then S.Summable_SETTL_LOSS_PAID		else T.Summable_SETTL_LOSS_PAID end		
				,T.Summable_SETTL_LAE									= case when  S.reg_Date = @CURRENT_REG_DATE then S.Summable_SETTL_LAE			else T.Summable_SETTL_LAE end		

				--If no cat code or current month change accidentyear else do not
				--,T.AccidentYear								= case when  S.reg_Date = @CURRENT_REG_DATE
				--												OR
				--												 S.CatCode =   ''				then S.AccidentYear									else T.AccidentYear end		
				,T.AccidentYear								= case when  S.reg_Date = @CURRENT_REG_DATE then S.AccidentYear					else T.AccidentYear end			
				,T.[CLMS_PROCSS_CLM_DEPT]					= case when  S.reg_Date = @CURRENT_REG_DATE then S.[CLMS_PROCSS_CLM_DEPT]		else T.[CLMS_PROCSS_CLM_DEPT] end	
				,t.ICP_CEDED_FLG							= CASE when  S.reg_Date = @CURRENT_REG_DATE then S.ICP_CEDED_FLG				else T.ICP_CEDED_FLG end	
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
				--,T.[SUMMABLE_NO_CLM_RBT]					= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_NO_CLM_RBT]					else T.[SUMMABLE_NO_CLM_RBT]		end
				--,T.[SUMMABLE_NO_CLM_RBT_USD]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_NO_CLM_RBT_USD]				else T.[SUMMABLE_NO_CLM_RBT_USD]		end
				,T.[SUMMABLE_funds_released_losses]			= case when  @CURRENT_REG_DATE = @CURRENT_REG_DATE then S.[SUMMABLE_funds_released_losses]		else T.[SUMMABLE_funds_released_losses]		end	
				,T.[SUMMABLE_funds_released_losses_USD]		= case when  @CURRENT_REG_DATE = @CURRENT_REG_DATE then S.[SUMMABLE_funds_released_losses_USD]	else T.[SUMMABLE_funds_released_losses_USD]		end	
				,T.[SUMMABLE_reinstatement_premium]			= case when  @CURRENT_REG_DATE = @CURRENT_REG_DATE then S.[SUMMABLE_reinstatement_premium]		else T.[SUMMABLE_reinstatement_premium]		end	
				,T.[SUMMABLE_reinstatement_premium_USD]		= case when  @CURRENT_REG_DATE = @CURRENT_REG_DATE then S.[SUMMABLE_reinstatement_premium_USD]	else T.[SUMMABLE_reinstatement_premium_USD]		end	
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
				--,T.[SUMMABLE_Ceded_NO_CLM_RBT]				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_NO_CLM_RBT]			else T.[SUMMABLE_Ceded_NO_CLM_RBT]		end
				--,T.[SUMMABLE_Ceded_NO_CLM_RBT_USD] 			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_NO_CLM_RBT_USD]		else T.[SUMMABLE_Ceded_NO_CLM_RBT_USD]		end		
				,T.[SUMMABLE_Ceded_funds_released_losses]	= case when  @CURRENT_REG_DATE = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_funds_released_losses]		else T.[SUMMABLE_Ceded_funds_released_losses]		end	
				,T.[SUMMABLE_Ceded_funds_released_losses_USD]	= case when  @CURRENT_REG_DATE = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_funds_released_losses_USD]	else T.[SUMMABLE_Ceded_funds_released_losses_USD]		end	
				,T.[SUMMABLE_Ceded_reinstatement_premium]	= case when  @CURRENT_REG_DATE = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_reinstatement_premium]		else T.[SUMMABLE_Ceded_reinstatement_premium]		end	
				,T.[SUMMABLE_Ceded_reinstatement_premium_USD]	= case when  @CURRENT_REG_DATE = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_reinstatement_premium_USD]	else T.[SUMMABLE_Ceded_reinstatement_premium_USD]		end	
				,T.[SUMMABLE_Ceded_OS_LOSS]  				= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_OS_LOSS] 			else T.[SUMMABLE_Ceded_OS_LOSS]  end
				,T.[SUMMABLE_Ceded_OS_LOSS_EXP] 			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_OS_LOSS_EXP] 		else T.[SUMMABLE_Ceded_OS_LOSS_EXP] end
				,T.[SUMMABLE_Ceded_OS_LOSS_USD]  			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_OS_LOSS_USD] 		else T.[SUMMABLE_Ceded_OS_LOSS_USD] end
				,T.[SUMMABLE_Ceded_OS_LOSS_EXP_USD]			= case when  S.reg_Date = @CURRENT_REG_DATE then S.[SUMMABLE_Ceded_OS_LOSS_EXP_USD] 	else T.[SUMMABLE_Ceded_OS_LOSS_EXP_USD] end
				,T.[MATCH_SOURCE_FLAG]						= case when  S.reg_Date = @CURRENT_REG_DATE then  1										else 0 end 
			-- Daily Movement Differences for Incurred and Paid

				,T.[Daily_Movement_LOSS_PAID]				=	ISNULL(S.SUMMABLE_LOSS_PAID,0)				- ISNULL(T.SUMMABLE_LOSS_PAID,0)
				,T.[Daily_Movement_LAE]						=	ISNULL(S.SUMMABLE_LAE,0)					- ISNULL(T.SUMMABLE_LAE,0)
				,T.[Daily_Movement_CASH_LOSS_ADV_AMT]		=	ISNULL(S.SUMMABLE_CASH_LOSS_ADV_AMT,0)		- ISNULL(T.SUMMABLE_CASH_LOSS_ADV_AMT,0)
				,T.[Daily_Movement_CASH_LOSS_REFUND]		=	ISNULL(S.SUMMABLE_CASH_LOSS_REFUND,0)		- ISNULL(T.SUMMABLE_CASH_LOSS_REFUND,0)
				,T.[Daily_Movement_OS_LOSS]					=	ISNULL(S.SUMMABLE_OS_LOSS,0)				- ISNULL(T.SUMMABLE_OS_LOSS,0) 
				,T.[Daily_Movement_OS_LOSS_EXP]				=	ISNULL(S.SUMMABLE_OS_LOSS_EXP,0)			- ISNULL(T.SUMMABLE_OS_LOSS_EXP,0)

				,T.[Daily_Movement_LOSS_PAID_USD]			=	ISNULL(S.SUMMABLE_LOSS_PAID_USD,0)			- ISNULL(T.SUMMABLE_LOSS_PAID_USD,0)
				,T.[Daily_Movement_LAE_USD]					=	ISNULL(S.SUMMABLE_LAE_USD,0)				- ISNULL(T.SUMMABLE_LAE_USD,0)
				,T.[Daily_Movement_CASH_LOSS_ADV_AMT_USD]	=	ISNULL(S.SUMMABLE_CASH_LOSS_ADV_AMT_USD,0)	- ISNULL(T.SUMMABLE_CASH_LOSS_ADV_AMT_USD,0)
				,T.[Daily_Movement_CASH_LOSS_REFUND_USD]	=	ISNULL(S.SUMMABLE_CASH_LOSS_REFUND_USD,0)	- ISNULL(T.SUMMABLE_CASH_LOSS_REFUND_USD,0)
				,T.[Daily_Movement_OS_LOSS_USD]				=	ISNULL(S.SUMMABLE_OS_LOSS_USD,0)			- ISNULL(T.SUMMABLE_OS_LOSS_USD,0) 
				,T.[Daily_Movement_OS_LOSS_EXP_USD]			=	ISNULL(S.SUMMABLE_OS_LOSS_EXP_USD,0)		- ISNULL(T.SUMMABLE_OS_LOSS_EXP_USD,0)
  

			--  Store all the values that changed and had reg dates in prior months.  These should be reviewed and the row should be deleted in the the case that the update is approved.	
				,T.[Unmatched_Fields]=
					  CASE WHEN isnull(T.[aslob],'')					<> isnull(S.[aslob],'')						THEN 'aslob:' + isnull(T.aslob,'') + ' -> '  +  isnull(S.aslob,'')  ELSE '' END   
					+ CASE WHEN isnull(T.ceded_contract_NBR,'')			<> isnull(S.ceded_contract_NBR,'')			THEN CHAR(13)+CHAR(10)+ 'ceded_contract_NBR:' + isnull(T.ceded_contract_NBR,'') + ' -> '  +  isnull(S.ceded_contract_NBR,'')  ELSE '' END   
					+ CASE WHEN isnull(T.Financial_LOB,'')				<> isnull(S.Financial_LOB,'')				THEN CHAR(13)+CHAR(10)+ 'Financial_LOB:' + isnull(T.Financial_LOB,'') + ' -> '  +  isnull(S.Financial_LOB,'')  ELSE '' END   
					+ CASE WHEN isnull(T.t7_code,'')					<> isnull(S.t7_code,'')						THEN CHAR(13)+CHAR(10)+ 't7_code:' + isnull(T.t7_code,'') + ' -> '  +  isnull(S.T7_Code,'')  ELSE '' END
					+ CASE WHEN isnull(T.t8_code,'')					<> isnull(S.T8_Code,'')						THEN CHAR(13)+CHAR(10)+ 'T8_Code:' + isnull(T.T8_code,'') + ' -> '  +  isnull(S.T8_Code,'')  ELSE '' END   
					+ CASE WHEN isnull(T.t9_code,'')					<> isnull(S.T9_code,'')						THEN CHAR(13)+CHAR(10)+ 'T9_code:' + isnull(T.T9_code,'') + ' -> '  +  isnull(S.T9_code,'')  ELSE '' END   
					+ CASE WHEN isnull(T.InsurerCode,'')				<> isnull(S.InsurerCode,'')					THEN CHAR(13)+CHAR(10)+ 'InsurerCode:' + isnull(T.InsurerCode,'') + ' -> '  +  isnull(S.InsurerCode,'')  ELSE '' END   
					+ CASE WHEN isnull(T.[TIRS_ORIG_CURR_NAME],'')		<> isnull(S.[TIRS_ORIG_CURR_NAME],'')		THEN CHAR(13)+CHAR(10)+ 'TIRS_ORIG_CURR_NAME:' + isnull(T.[TIRS_ORIG_CURR_NAME],'') + ' -> '  +  isnull(S.[TIRS_ORIG_CURR_NAME],'')  ELSE '' END   
					+ CASE WHEN isnull(T.RPT_OFC_NM,'')				<> isnull(S.RPT_OFF_NAME,'')					THEN CHAR(13)+CHAR(10)+ 'RPT_OFC_NM:' + isnull(T.RPT_OFC_NM,'') + ' -> '  +  isnull(S.RPT_OFF_NAME,'')  ELSE '' END   
					+ CASE WHEN isnull(T.actuariallob,'')			<> isnull(S.actuariallob,'')					THEN CHAR(13)+CHAR(10)+ 'actuariallob:' + isnull(T.actuariallob,'') + ' -> '  +  isnull(S.actuariallob,'')  ELSE '' END   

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

					+ CASE WHEN isnull(CAST(T.SETTL_RPTCURR1  AS numeric(9,6)),0)						<> isnull(CAST(S.SETTL_RPTCURR1  AS numeric(9,6)),0)	THEN CHAR(13)+CHAR(10)+'SETTL_RPTCURR1:'  + convert(varchar, isnull(T.SETTL_RPTCURR1,0), 1) +  ' -> '   +  convert(varchar, isnull(S.SETTL_RPTCURR1,0), 1) ELSE '' END   
					+ CASE WHEN isnull(CAST(T.SETTL_RPTCURR2  AS numeric(9,6)),0)						<> isnull(CAST(S.SETTL_RPTCURR2  AS numeric(9,6)),0)	THEN CHAR(13)+CHAR(10)+'SETTL_RPTCURR2:'  + convert(varchar, isnull(T.SETTL_RPTCURR2,0), 1) +  ' -> '   +  convert(varchar, isnull(S.SETTL_RPTCURR2,0), 1) ELSE '' END   


					+ CASE WHEN isnull(T.Summable_SETTL_LOSS_PAID,0)	<> isnull(S.Summable_SETTL_LOSS_PAID,0)		THEN CHAR(13)+CHAR(10)+ 'Summable_SETTL_LOSS_PAID:' + convert(varchar, isnull(T.Summable_SETTL_LOSS_PAID,0), 1) + ' -> '  +  convert(varchar, isnull(S.Summable_SETTL_LOSS_PAID,0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.Summable_SETTL_LAE,0)			<> isnull(S.Summable_SETTL_LAE,0)			THEN CHAR(13)+CHAR(10)+ 'Summable_SETTL_LAE:'		+ convert(varchar, isnull(T.Summable_SETTL_LAE,0), 1)		+ ' -> '  +  convert(varchar, isnull(S.Summable_SETTL_LAE,0), 1)	   ELSE '' END   

					+ CASE WHEN isnull(T.AccidentYear,'')				<> isnull(S.AccidentYear,'')				THEN CHAR(13)+CHAR(10)+  'AccidentYear:' + isnull(T.AccidentYear,'') + ' -> '  +  isnull(S.AccidentYear,'') + ' ' ELSE '' END   

					+ CASE WHEN isnull(T.solvency_II_regulatory_key,0)	<> isnull(S.solvency_II_regulatory_key,0)	THEN CHAR(13)+CHAR(10)+ 'solvency_II_regulatory_key:' + isnull(cast (T.solvency_II_regulatory_key as varchar),'') + ' -> '  +  isnull(cast(S.solvency_II_regulatory_key as varchar),'')  ELSE '' END   
								
					+ CASE WHEN isnull(T.[CLMS_PROCSS_CLM_DEPT],'')		<> isnull(S.[CLMS_PROCSS_CLM_DEPT],'')		THEN CHAR(13)+CHAR(10)+ 'CLMS_PROCSS_CLM_DEPT:' + isnull(T.[CLMS_PROCSS_CLM_DEPT],'')		 + ' -> '	+  isnull(S.[CLMS_PROCSS_CLM_DEPT],'')  ELSE '' END   
					+ CASE WHEN isnull(T.ICP_CEDED_FLG,'')				<> isnull(S.ICP_CEDED_FLG,'')				THEN CHAR(13)+CHAR(10)+ 'ICP_CEDED_FLG:' + isnull(T.ICP_CEDED_FLG,'')		 + ' -> '	+  isnull(S.ICP_CEDED_FLG,'')  ELSE '' END   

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
					--+ CASE WHEN isnull(T.[SUMMABLE_NO_CLM_RBT],0)			<> isnull(S.[SUMMABLE_NO_CLM_RBT],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_NO_CLM_RBT:' + convert(varchar, isnull(T.[SUMMABLE_NO_CLM_RBT],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_NO_CLM_RBT],0), 1) ELSE '' END   
					--+ CASE WHEN isnull(T.[SUMMABLE_NO_CLM_RBT_USD],0)		<> isnull(S.[SUMMABLE_NO_CLM_RBT_USD],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_NO_CLM_RBT_USD:' + convert(varchar, isnull(T.[SUMMABLE_NO_CLM_RBT_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_NO_CLM_RBT_USD],0), 1) ELSE '' END   
				----
					+ CASE WHEN isnull(T.[SUMMABLE_funds_released_losses],0)	<> isnull(S.[SUMMABLE_funds_released_losses],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_funds_released_losses:' + convert(varchar, isnull(T.[SUMMABLE_funds_released_losses],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_funds_released_losses],0), 1) ELSE '' END   		
					+ CASE WHEN isnull(T.[SUMMABLE_funds_released_losses_USD],0)<> isnull(S.[SUMMABLE_funds_released_losses_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_funds_released_losses_USD:' + convert(varchar, isnull(T.[SUMMABLE_funds_released_losses_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_funds_released_losses_USD],0), 1) ELSE '' END   		
					+ CASE WHEN isnull(T.[SUMMABLE_reinstatement_premium],0)	<> isnull(S.[SUMMABLE_reinstatement_premium],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_reinstatement_premium:' + convert(varchar, isnull(T.[SUMMABLE_reinstatement_premium],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_reinstatement_premium],0), 1) ELSE '' END   		
					+ CASE WHEN isnull(T.[SUMMABLE_reinstatement_premium_USD],0)<> isnull(S.[SUMMABLE_reinstatement_premium_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_reinstatement_premium_USD:' + convert(varchar, isnull(T.[SUMMABLE_reinstatement_premium_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_reinstatement_premium_USD],0), 1) ELSE '' END   		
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
					--+ CASE WHEN isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT],0)				<> isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT],0)				THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_NO_CLM_RBT:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT],0), 1) ELSE '' END   
					--+ CASE WHEN isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0)			<> isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_NO_CLM_RBT_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_NO_CLM_RBT_USD],0), 1) ELSE '' END   
					+ CASE WHEN isnull(T.[SUMMABLE_Ceded_funds_released_losses],0)	<> isnull(S.[SUMMABLE_Ceded_funds_released_losses],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_Ceded_funds_released_losses:' + convert(varchar, isnull(T.[SUMMABLE_Ceded_funds_released_losses],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Ceded_funds_released_losses],0), 1) ELSE '' END   		
					+ CASE WHEN isnull(T.[SUMMABLE_Ceded_funds_released_losses_USD],0)	<> isnull(S.[SUMMABLE_Ceded_funds_released_losses_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_Ceded_funds_released_losses_USD:' + convert(varchar, isnull(T.[SUMMABLE_Ceded_funds_released_losses_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Ceded_funds_released_losses_USD],0), 1) ELSE '' END   		
					+ CASE WHEN isnull(T.[SUMMABLE_Ceded_reinstatement_premium],0)	<> isnull(S.[SUMMABLE_Ceded_reinstatement_premium],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_Ceded_reinstatement_premium:' + convert(varchar, isnull(T.[SUMMABLE_Ceded_reinstatement_premium],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Ceded_reinstatement_premium],0), 1) ELSE '' END   		
					+ CASE WHEN isnull(T.[SUMMABLE_Ceded_reinstatement_premium_USD],0)	<> isnull(S.[SUMMABLE_Ceded_reinstatement_premium_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_Ceded_reinstatement_premium_USD:' + convert(varchar, isnull(T.[SUMMABLE_Ceded_reinstatement_premium_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_Ceded_reinstatement_premium_USD],0), 1) ELSE '' END   		
					
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_OS_LOSS],0)			<> isnull(S.[SUMMABLE_CEDED_OS_LOSS],0)			THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_OS_LOSS:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_OS_LOSS],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_OS_LOSS],0), 1) ELSE '' END  
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_OS_LOSS_EXP],0)		<> isnull(S.[SUMMABLE_CEDED_OS_LOSS_EXP],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_OS_LOSS_EXP:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_OS_LOSS_EXP],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_OS_LOSS_EXP],0), 1) ELSE '' END  
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_OS_LOSS_USD],0)		<> isnull(S.[SUMMABLE_CEDED_OS_LOSS_USD],0)		THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_OS_LOSS_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_OS_LOSS_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_OS_LOSS_USD],0), 1) ELSE '' END  			 
					+ CASE WHEN isnull(T.[SUMMABLE_CEDED_OS_LOSS_EXP_USD],0)	<> isnull(S.[SUMMABLE_CEDED_OS_LOSS_EXP_USD],0)	THEN CHAR(13)+CHAR(10)+ 'SUMMABLE_CEDED_OS_LOSS_EXP_USD:' + convert(varchar, isnull(T.[SUMMABLE_CEDED_OS_LOSS_EXP_USD],0), 1) + ' -> '  +  convert(varchar, isnull(S.[SUMMABLE_CEDED_OS_LOSS_EXP_USD],0), 1) ELSE '' END   
								
		WHEN NOT MATCHED BY SOURCE AND  T.reg_Date >= @CURRENT_REG_DATE AND EXISTS (SELECT 1 FROM #base_key BK WHERE bk.CONTRACT_NBR=T.CONTRACT_NBR)
			THEN DELETE
		when NOT MATCHED BY SOURCE AND  T.reg_Date < @CURRENT_REG_DATE
		THEN 	UPDATE  SET T.[MATCH_SOURCE_FLAG]	= IIF( EXISTS (SELECT 1 FROM #base_key BK WHERE bk.CONTRACT_NBR=T.CONTRACT_NBR), 0,1),
							T.[Unmatched_Fields]	= IIF( EXISTS (SELECT 1 FROM #base_key BK WHERE bk.CONTRACT_NBR=T.CONTRACT_NBR),'Row no longer exists in source','Not updated this load')	
		WHEN NOT MATCHED BY TARGET 
		THEN INSERT (  [TREATY_NBR] ,  [UNDERWRITING_YEAR] ,ceded_contract_NBR	,  [CONTRACT_NBR] ,  [TIRS_ORIG_CURR_CD] ,	settl_curr_cd,    [TIRS_ORIG_CURR_NAME] ,  [lob_name] ,  [AccidentYear] ,  [aslob] ,  [CLMS_PROCSS_CLM_DEPT]  ,ICP_CEDED_FLG,     [TIRS_UW_ASSM_CEDED_NAME] ,  [Financial_LOB]	  ,[T7_Code]  ,[T8_Code]	  ,[T9_code] , [InsurerCode] ,actuariallob,		  RPT_OFC_NM,	  [reg_date] ,   [TIRS_CLM_CD] ,   Claim_NBR ,  CatCode,   [CAT_KEY], /*[CLAIMLOSSDATE],*/  [Summable_LOSS_PAID] ,  [SUMMABLE_LOSS_PAID_USD] ,  [SUMMABLE_LOSS_EXP_PAID] ,  [SUMMABLE_LOSS_EXP_PAID_USD] ,  [SUMMABLE_LAE] ,  [SUMMABLE_LAE_USD] ,  [SUMMABLE_CASH_LOSS_ADV_AMT] ,  [SUMMABLE_CASH_LOSS_ADV_AMT_USD] ,  [SUMMABLE_CASH_LOSS_REFUND] ,  [SUMMABLE_CASH_LOSS_REFUND_USD] ,/*  [SUMMABLE_NO_CLM_RBT] ,  [SUMMABLE_NO_CLM_RBT_USD] ,*/  [SUMMABLE_funds_released_losses],   [SUMMABLE_funds_released_losses_USD],	  [SUMMABLE_reinstatement_premium],   [SUMMABLE_reinstatement_premium_USD],	  [SUMMABLE_OS_LOSS] ,  [SUMMABLE_OS_LOSS_EXP] ,  [SUMMABLE_OS_LOSS_USD] ,  [SUMMABLE_OS_LOSS_EXP_USD] ,  [Summable_Ceded_LOSS_PAID] ,  [SUMMABLE_Ceded_LOSS_PAID_USD] ,  [SUMMABLE_Ceded_LOSS_EXP_PAID] ,  [SUMMABLE_Ceded_LOSS_EXP_PAID_USD] ,  [SUMMABLE_Ceded_LAE] ,  [SUMMABLE_Ceded_LAE_USD] ,  [SUMMABLE_Ceded_CASH_LOSS_ADV_AMT] ,  [SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD] ,  [SUMMABLE_Ceded_CASH_LOSS_REFUND] ,  [SUMMABLE_Ceded_CASH_LOSS_REFUND_USD] ,/*  [SUMMABLE_Ceded_NO_CLM_RBT] ,  [SUMMABLE_Ceded_NO_CLM_RBT_USD] ,*/  [SUMMABLE_Ceded_funds_released_losses],	  [SUMMABLE_Ceded_funds_released_losses_USD],     [SUMMABLE_Ceded_reinstatement_premium],	  [SUMMABLE_Ceded_reinstatement_premium_USD],   [SUMMABLE_Ceded_OS_LOSS] ,  [SUMMABLE_Ceded_OS_LOSS_EXP] ,  [SUMMABLE_Ceded_OS_LOSS_USD] ,  [SUMMABLE_Ceded_OS_LOSS_EXP_USD], [SOURCE],[MBU],[L01],[L02],[L03],[L04],[L06],[l07],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD],RPTCURR1,RPTCURR2,SETTL_RPTCURR1,SETTL_RPTCURR2,Summable_SETTL_LOSS_PAID,Summable_SETTL_LAE		,Daily_Movement_LOSS_PAID	,Daily_Movement_LAE	,Daily_Movement_CASH_LOSS_ADV_AMT	,Daily_Movement_CASH_LOSS_REFUND	,Daily_Movement_OS_LOSS	,Daily_Movement_OS_LOSS_EXP	,Daily_Movement_LOSS_PAID_USD	,Daily_Movement_LAE_USD	,Daily_Movement_CASH_LOSS_ADV_AMT_USD	,Daily_Movement_CASH_LOSS_REFUND_USD	,Daily_Movement_OS_LOSS_USD	,Daily_Movement_OS_LOSS_EXP_USD 	,MATCH_SOURCE_FLAG												, adjustmenttype,	[unmatched_fields]																																				,solvency_II_regulatory_key )
			 VALUES (S.[TREATY_NBR] ,S.[UNDERWRITING_YEAR] ,S.ceded_contract_NBR,S.[CONTRACT_NBR] ,S.[TIRS_ORIG_CURR_CD] ,S.settl_curr_cd,	S.[TIRS_ORIG_CURR_NAME] ,S.[lob_name] ,S.[AccidentYear] ,S.[aslob] ,S.[CLMS_PROCSS_CLM_DEPT] ,s.ICP_CEDED_FLG,	S.[TIRS_UW_ASSM_CEDED_NAME] ,S.[Financial_lOB]	,S.[T7_Code],S.[T8_Code]	,S.[T9_code] , S.InsurerCode ,S.actuariallob,	S.RPT_OFF_NAME,	S.[reg_date] , S.[TIRS_CLM_CD] , S.Claim_NBR ,S.CatCode, S.[CAT_KEY], /*S.CLAIMLOSSDATE,*/S.[Summable_LOSS_PAID] ,S.[SUMMABLE_LOSS_PAID_USD] ,S.[SUMMABLE_LOSS_EXP_PAID] ,S.[SUMMABLE_LOSS_EXP_PAID_USD] ,S.[SUMMABLE_LAE] ,S.[SUMMABLE_LAE_USD] ,S.[SUMMABLE_CASH_LOSS_ADV_AMT] ,S.[SUMMABLE_CASH_LOSS_ADV_AMT_USD] ,S.[SUMMABLE_CASH_LOSS_REFUND] ,S.[SUMMABLE_CASH_LOSS_REFUND_USD] ,/*S.[SUMMABLE_NO_CLM_RBT] ,S.[SUMMABLE_NO_CLM_RBT_USD] ,*/S.[SUMMABLE_funds_released_losses], S.[SUMMABLE_funds_released_losses_USD],	S.[SUMMABLE_reinstatement_premium], S.[SUMMABLE_reinstatement_premium_USD], S.[SUMMABLE_OS_LOSS] ,S.[SUMMABLE_OS_LOSS_EXP] ,S.[SUMMABLE_OS_LOSS_USD] ,S.[SUMMABLE_OS_LOSS_EXP_USD] ,S.[Summable_Ceded_LOSS_PAID] ,S.[SUMMABLE_Ceded_LOSS_PAID_USD] ,S.[SUMMABLE_Ceded_LOSS_EXP_PAID] ,S.[SUMMABLE_Ceded_LOSS_EXP_PAID_USD] ,S.[SUMMABLE_Ceded_LAE] ,S.[SUMMABLE_Ceded_LAE_USD] ,S.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT] ,S.[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD] ,S.[SUMMABLE_Ceded_CASH_LOSS_REFUND] ,S.[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD] ,/*S.[SUMMABLE_Ceded_NO_CLM_RBT] ,S.[SUMMABLE_Ceded_NO_CLM_RBT_USD] ,*/S.[SUMMABLE_Ceded_funds_released_losses],   S.[SUMMABLE_Ceded_funds_released_losses_USD],   S.[SUMMABLE_Ceded_reinstatement_premium],   S.[SUMMABLE_Ceded_reinstatement_premium_USD], S.[SUMMABLE_Ceded_OS_LOSS], S.[SUMMABLE_Ceded_OS_LOSS_EXP] ,S.[SUMMABLE_Ceded_OS_LOSS_USD] ,S.[SUMMABLE_Ceded_OS_LOSS_EXP_USD], [Source],[MBU],[L01],[L02],[L03],[L04],[L06],[L07],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD],RPTCURR1,RPTCURR2,SETTL_RPTCURR1,SETTL_RPTCURR2,Summable_SETTL_LOSS_PAID,Summable_SETTL_LAE		,Summable_LOSS_PAID			,SUMMABLE_LAE		,SUMMABLE_CASH_LOSS_ADV_AMT			,SUMMABLE_CASH_LOSS_REFUND			,SUMMABLE_OS_LOSS		,SUMMABLE_OS_LOSS_EXP		,SUMMABLE_LOSS_PAID_USD			,SUMMABLE_LAE_USD		,SUMMABLE_CASH_LOSS_ADV_AMT_USD			,SUMMABLE_CASH_LOSS_REFUND_USD			,SUMMABLE_OS_LOSS_USD		,SUMMABLE_OS_LOSS_EXP_USD			,case when  S.reg_Date =  @CURRENT_REG_DATE then 1 else 0 end	, adjustmenttype,	case when  S.reg_Date =  @CURRENT_REG_DATE then '' else 'Row was added for Reg Date that is not current: '+ CONVERT(VARCHAR(10), @CURRENT_REG_DATE, 111) end	,solvency_II_regulatory_key )  ;
		



		DROP TABLE #base_key
		DROP TABLE #OS_LOSS_Prep
		DROP TABLE #OS_LOSS_Prep2
		DROP TABLE #OS_LOSS	
		DROP TABLE #CLM_LOAD
		DROP TABLE #accounting_periods
		DROP TABLE #OS_LOSS_AY
		DROP TABLE #ACCOUNTING_LOSS_PAID
		DROP TABLE #ACCOUNTING_LOSS_PAID_AY
		DROP TABLE #CLM_LOSS_PAID_OSLR 
		DROP TABLE #CLM_LOSS_PAID_OSLR_INFO
		DROP TABLE #TOPSIDES
		DROP TABLE #find_missing
		DROP TABLE #LGC
		DROP TABLE #acct_doc
		DROP TABLE #CLM_HIST
		DROP TABLE #CLAIM_TRANS
		DROP TABLE #B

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

