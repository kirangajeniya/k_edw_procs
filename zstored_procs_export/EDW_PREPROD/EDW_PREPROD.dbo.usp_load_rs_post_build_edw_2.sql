-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_post_build_edw_2


CREATE PROCEDURE [dbo].[usp_load_rs_post_build_edw_2]  
    (  
      @p_source_key TINYINT  
    )  
AS 
/***********************************************************************************************************
12-11-2020    Punna Reddy  EDW-6322 update only is_procede = 0 records (for Ceded Claims)
01-Dec-2020   EDW-6446 update transref1 for delayed docno/trtyri stamping which is causing blank TRANS_REF1 
12-Jan-2021	  change to handle null in non-procede rows and delayed docno transref2 correction
03-Feb-2021   FX transaction update in RSDA for singapore based on report currency value
10-May-2023   Punna Reddy CDP-244 HK TRANS_REF1 update for GST Recoverable
20-Jul_2023   PR          CDP-307 eBAo SG GST Automation
02-May_2024   PR          CDP-604 AT work for AU-eBao - Paper transaction - Claim Fund
20-May-2024   PR          CDP-593 EDW Work to identify GST Payable transactions (26404)& GST Internal Adjustnments
2024-10-01    PR          CDP-772 AT for Credit Note & Debit Note
2025-05-09    Vl.Savchuk  DENG-59 Updating of RS_DIRECT_* records created by current build only
*************************************************************************************************************/
  
    SET NOCOUNT ON;  
    -- SET ANSI_WARNINGS OFF   
  
    DECLARE @vs_process_name VARCHAR(100),  
        @vn_last_processed_event_id BIGINT,  
        @vn_max_event_id BIGINT,  
        @vdt_process_start_datetime DATETIME,  
        @vdt_process_end_datetime DATETIME,  
        @vn_rows_processed BIGINT,  
        @vdt_data_datetime DATETIME,  
        @vs_user_message VARCHAR(8000),  
        @vn_error INT,  
        @vn_error_severity INT,  
        @vn_error_state INT,  
        @vs_object_name VARCHAR(50);  
  
    SET @vn_error = 0;  
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);  
    SET @vn_rows_processed = 0;  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;  
  
    BEGIN TRY  
  
  DECLARE @accounting_period_date DATETIME;  
        SELECT @accounting_period_date = current_partition_date  
        FROM EDW_PREPROD.dbo.partition_manager  
        WHERE table_name = 'ALL';  

  DECLARE @build_start_datetime DATETIME = ETL.build.GetCurrentBuildStartDateTime()
  DECLARE @builds_count INT = ETL.build.GetBuildsCountForPeriod(CAST(@accounting_period_date AS DATE))
  
  DECLARE @startdate DATE,  
     @enddate DATE  
   SELECT @startdate = CONVERT(DATE,pap.accounting_period_close_date + 1) ,  
     @enddate = CONVERT(DATE,ap.accounting_period_close_date)   
   FROM EDW_PREPROD.dbo.accounting_periods ap   
     LEFT JOIN EDW_PREPROD.dbo.accounting_periods pap ON pap.accounting_period_date = DATEADD(MONTH,-1,ap.accounting_period_date)  
   WHERE ap.accounting_period_date = @accounting_period_date ;  
  
    
  BEGIN TRANSACTION  
  
   IF (@p_source_key = 6)  
   -- =============================================  
   -- Description: Linking Claim transactions with the Cash references  
   -- Premium Labuan Claims  
   -- =============================================  
   BEGIN  
      
  		IF OBJECT_ID('tempdb.dbo.#src_gross_paid') IS NOT NULL  
		DROP TABLE #src_gross_paid;  
  
		SELECT  cl3.claim,  
				LTRIM(RTRIM(cl3.claim)) + '-' + 'GP' + '-'  
				 + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '-'  
				 + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '-'   
				 + LTRIM(RTRIM(cl3.cpc_cd)) + '-'  
				 + LTRIM(RTRIM(cl3.trnty1)) + '-'  
				 + LTRIM(RTRIM(cl3.branch)) + '-'  
				 + LTRIM(RTRIM(cl3.docno)) AS ref,  
				cl3.trnty1 +'_'+cl3.docno + '_' + c3.acno AS TRANSREF1,
				CASE WHEN SUBSTRING(c3.acno,1,1) IN ('A','M','Y','Z') AND x.acno IS NOT NULL AND ISNULL(x.crper,0) != 90 THEN DATEADD(dd,60,CAST(cs.trndat AS DATE) ) 
					 ELSE DATEADD(dd,90,CAST(cs.trndat AS DATE) ) END AS settlementduedate
		INTO	#src_gross_paid  
		FROM	AW_SRC.premium_labuan.clm130 AS cl3  
				LEFT JOIN AW_SRC.premium_labuan.clm100 AS c ON c.claim = cl3.claim  
				LEFT JOIN AW_SRC.premium_labuan.clm200 AS c3 ON c3.docno = cl3.docno AND c3.trnty1 = cl3.trnty1
				LEFT JOIN AW_SRC.premium_labuan.acm001 AS cs ON cs.trndat >= @startdate AND cs.trnty1 IN ('X','W','Y','Z') 
																AND cs.trnty1 = cl3.trnty1 
																AND cs.docno = cl3.docno 
																AND IIF(cl3.trnty1 IN ('Y','Z'),'0',cs.acno) = IIF(cl3.trnty1 IN ('Y','Z'),'0',c3.acno)
				LEFT JOIN AW_SRC.premium_labuan.xmm600 AS x ON x.acno = c3.acno
		WHERE	cl3.trndat BETWEEN @startdate AND @enddate;  

		UPDATE	rdu  
		SET		rdu.TRANS_REF1 = scp.TRANSREF1,
				rdu.SETTL_DUE_DT = scp.settlementduedate  
		FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu  
				INNER JOIN EDW_PREPROD.cognos.att_orig_curr AS aoc ON aoc.old_be_id = rdu.ORIG_ORIG_CURR_OID AND aoc.end_date = '9999-12-31'  
				INNER JOIN #src_gross_paid AS scp ON scp.ref = rdu.TRANSACTION_REFERENCE COLLATE DATABASE_DEFAULT  
		WHERE	rdu.source_key = 6  
				AND rdu.accounting_period_date = @accounting_period_date 
				AND (rdu.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdu.accounting_period_date, rdu.insert_datetime, @builds_count) = 1 )
				AND rdu.JRNL_OID = '486660' 
				AND (rdu.AUTH_CLM_PD != 0 OR LAE != 0.00);  
  
  
		IF OBJECT_ID('tempdb.dbo.#src_ceded_paid') IS NOT NULL  
		DROP TABLE #src_ceded_paid;  
  
		SELECT	cl3.claim,  
				LTRIM(RTRIM(cl3.claim)) + '-' + 'CP' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '-'  
				+ LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'  
				+ LTRIM(RTRIM(cl3.orgtrn)) + '-' + LTRIM(RTRIM(cl3.rico)) + '-' + LTRIM(RTRIM(cl3.csftq)) + '-'  
				+ LTRIM(RTRIM(cl3.currec)) + '-' + LTRIM(RTRIM(cl3.trndoc)) + '-' + LTRIM(RTRIM(cl3.orgdoc)) AS ref,cl3.ramtl,  
				IIF(cl3.acno ='',cl3.trndoc,cl3.accdoc) AS docno,  
				IIF(cl3.acno ='',cl3.rico,cl3.acno) AS acno,
				CASE WHEN SUBSTRING(IIF(cl3.acno ='',cl3.rico,cl3.acno),1,1) IN ('A','M','Y','Z') AND x.acno IS NOT NULL AND ISNULL(x.crper,0) != 90 THEN DATEADD(dd,60,CAST(cs.trndat AS DATE) ) 
					 ELSE DATEADD(dd,90,CAST(cs.trndat AS DATE) ) END AS settlementduedate
		INTO    #src_ceded_paid  
		FROM	AW_SRC.premium_labuan.clm301 AS cl3
				LEFT JOIN AW_SRC.premium_labuan.acm001 AS cs ON cs.trndat >= @startdate AND cs.trnty1 IN ('X','W','Y','Z') 
															AND cs.trnty1 = LEFT(IIF(cl3.acno ='',cl3.trndoc,cl3.accdoc),1)
															AND cs.docno = SUBSTRING(IIF(cl3.acno ='',cl3.trndoc,cl3.accdoc),2,10) 
															AND cs.acno = IIF(cl3.acno ='',cl3.rico,cl3.acno)
				LEFT JOIN AW_SRC.premium_labuan.xmm600 AS x ON x.acno = IIF(cl3.acno ='',cl3.rico,cl3.acno)  
		WHERE	cl3.trndat BETWEEN @startdate AND @enddate  
  
  
		UPDATE	rdu  
		SET		rdu.TRANS_REF1 = LEFT(scp.docno,1) + '_' + SUBSTRING(scp.docno,2,10) + '_' + scp.acno,
				rdu.SETTL_DUE_DT = scp.settlementduedate  
		FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu  
				INNER JOIN EDW_PREPROD.cognos.att_orig_curr AS aoc ON aoc.old_be_id = rdu.ORIG_ORIG_CURR_OID AND aoc.end_date = '9999-12-31'  
				INNER JOIN #src_ceded_paid AS scp ON scp.ref = rdu.TRANSACTION_REFERENCE COLLATE DATABASE_DEFAULT  
		WHERE	rdu.source_key = 6
				AND rdu.accounting_period_date = @accounting_period_date
				AND (rdu.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdu.accounting_period_date, rdu.insert_datetime, @builds_count) = 1 )
				AND rdu.JRNL_OID = '486660'
				AND (rdu.AUTH_CLM_PD_RI != 0 OR rdu.CEDED_LAE != 0.00)  
				AND ISNULL(rdu.is_procede,0) = 0
				
		--Code for delayed docno/trtyri stamping which is causing blank TRANS_REF1 		
		
		IF OBJECT_ID('tempdb.dbo.#LB_ceded_prem') IS NOT NULL  
			DROP TABLE #LB_ceded_prem;  

			SELECT CAST(d.endcnt AS VARCHAR(3)) + '_' + CAST(d.riskgp AS VARCHAR(3)) + '_' + CAST(d.riskno AS VARCHAR(3))+
										CAST(ct.endcnt AS VARCHAR(3))+ '_' + CAST(ct.c_enct AS VARCHAR(3)) + '_' + ct.csftq AS TransactionRef2
				,CONCAT( cm.trtyri, '_' ,cm.docri , '_' ,IIF(cm.acno='',cm.rico,cm.acno)) AS TransactionRef1
				,CONCAT(cm.policy , '_' , CAST(cm.rencnt AS VARCHAR(10)) , '_' , d.class ) AS PolicySectionDetailCode
				,cm.rico
			INTO #LB_ceded_prem
			FROM AW_SRC.premium_labuan.uwm200 as cm
				LEFT JOIN AW_SRC.premium_labuan.uwd200 as ct
						ON cm.policy = ct.policy
						AND cm.rencnt = ct.rencnt  AND cm.endcnt = ct.endcnt 
						AND cm.csftq = ct.csftq AND cm.rico = ct.rico
				LEFT JOIN AW_SRC.premium_labuan.uwm120 AS d 
						ON d.policy = ct.policy AND ct.rencnt = ct.rencnt 
						AND d.endcnt = ct.endcnt AND d.riskgp = ct.riskgp AND d.riskno = ct.riskno
			WHERE cm.releas = 1
			AND ISNULL(cm.deleted_flag,0)  = 0
			AND ISNULL(ct.deleted_flag,0)  = 0
			AND cm.trndat BETWEEN @startdate AND @enddate
			AND ct.ripr+ct.ric1+ct.ric2 != 0

			UPDATE  RDU
			SET RDU.TRANS_REF1 = ST.TransactionRef1
			FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu WITH(NOLOCK)
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK)    ON mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
				INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI AS mpr WITH(NOLOCK)        ON mpr.BE_ID = rdu.CEDED_MSTR_PLCY_OID
				INNER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW AS mpe                ON mpe.BE_ID = rdu.PART_OID
				LEFT JOIN #LB_ceded_prem st     ON mpd.PLCY_SECT_CD = st.PolicySectionDetailCode COLLATE DATABASE_DEFAULT
												AND rdu.TRANS_REF2 = st.TransactionRef2 COLLATE DATABASE_DEFAULT
												AND IIF(mpr.PLCY_TYPE_CD = 'TTY',mpr.PLCY_CD,mpe.PART_CD) = 'PLB'+st.rico COLLATE DATABASE_DEFAULT
			WHERE    rdu.source_key = @p_source_key
				AND rdu.accounting_period_date = @accounting_period_date
				AND (rdu.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdu.accounting_period_date, rdu.insert_datetime, @builds_count) = 1 )
				AND rdu.GROSS_RI_OID = '486618'
				AND rdu.JRNL_OID = '486656'
				AND ISNULL(rdu.is_procede,0) = 0	
				AND rdu.TRANS_REF1 <> st.TransactionRef1 COLLATE DATABASE_DEFAULT		
  
   END  

  
  IF (@p_source_key = 5)  
   -- =============================================  
   -- Description: Linking Claim transactions with the Cash references  
   -- Premium Labuan Claims  
   -- =============================================  
   BEGIN  
      
  
    IF OBJECT_ID('tempdb.dbo.#SG_gross_paid') IS NOT NULL  
    DROP TABLE #SG_gross_paid;  
  
    SELECT	cl3.claim,  
			LTRIM(RTRIM(cl3.claim)) + '-' + 'GP' + '-'  
             + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '-'  
             + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '-'   
             + LTRIM(RTRIM(cl3.cpc_cd)) + '-'  
             + LTRIM(RTRIM(cl3.trnty1)) + '-'  
             + LTRIM(RTRIM(cl3.branch)) + '-'  
             + LTRIM(RTRIM(cl3.docno)) AS ref,  
			cl3.trnty1 +'_'+cl3.docno + '_' + IIF(cl3.trnty1 IN ('Y','Z'),'',c3.acno) AS TRANSREF1,

			CASE WHEN SUBSTRING(ISNULL(c3.acno,'-9999'),1,1) IN ('A','M','Y','Z') AND x.acno IS NOT NULL AND ISNULL(x.crper,0) != 90 THEN DATEADD(dd,60,CAST(cs.trndat AS DATE) ) 
				 ELSE DATEADD(dd,90,CAST(cs.trndat AS DATE) ) END AS settlementduedate 
    INTO	#SG_gross_paid  
    FROM	AW_SRC.premium_singapore.clm130 AS cl3  
			LEFT JOIN AW_SRC.premium_singapore.clm100 AS c ON c.claim = cl3.claim  
			LEFT JOIN AW_SRC.premium_singapore.clm200 AS c3 ON c3.docno = cl3.docno AND c3.trnty1 = cl3.trnty1
			LEFT JOIN AW_SRC.premium_singapore.acm001 AS cs ON cs.trndat >= @startdate AND cs.trnty1 IN ('X','W','Y','Z') 
																AND cs.trnty1 = cl3.trnty1 
																AND cs.docno = cl3.docno 
																AND IIF(cl3.trnty1 IN ('Y','Z'),'0',cs.acno) = IIF(cl3.trnty1 IN ('Y','Z'),'0',c3.acno)
			LEFT JOIN AW_SRC.premium_singapore.xmm600 AS x ON x.acno = c3.acno
    WHERE	cl3.trndat BETWEEN @startdate AND @enddate  
			AND cl3.net_d != 0.00   
			AND ISNULL(cl3.releas, 0)=1;  
  
    UPDATE	rdu  
    SET		rdu.TRANS_REF1 = scp.TRANSREF1,
			rdu.SETTL_DUE_DT = scp.settlementduedate  
    FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu  
			INNER JOIN #SG_gross_paid AS scp ON scp.ref = rdu.TRANSACTION_REFERENCE COLLATE DATABASE_DEFAULT  
    WHERE	rdu.source_key = 5  
			AND rdu.accounting_period_date = @accounting_period_date  
			AND (rdu.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdu.accounting_period_date, rdu.insert_datetime, @builds_count) = 1 )
			AND (rdu.AUTH_CLM_PD != 0 OR LAE != 0.00)

  
  
    IF OBJECT_ID('tempdb.dbo.#SG_ceded_paid') IS NOT NULL  
    DROP TABLE #SG_ceded_paid;  
  
    SELECT cl3.claim,  
                       LTRIM(RTRIM(cl3.claim)) + '-' + 'CP' + '-' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '-'  
                                          + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '-' + LTRIM(RTRIM(cl3.cpc_cd)) + '-'  
                                              + LTRIM(RTRIM(cl3.orgtrn)) + '-' + LTRIM(RTRIM(cl3.csftq)) + '-'  
                                              + LTRIM(RTRIM(cl3.currec)) + '-' + LTRIM(RTRIM(cl3.trndoc)) + '-' + LTRIM(RTRIM(cl3.orgdoc)) AS ref,cl3.ramtl,  
			IIF(cl3.acno ='',cl3.trndoc,cl3.accdoc) AS docno,  
			IIF(cl3.acno ='',cl3.rico,cl3.acno) AS acno,
			CASE WHEN SUBSTRING(IIF(cl3.acno ='',cl3.rico,cl3.acno),1,1) IN ('A','M','Y','Z') AND x.acno IS NOT NULL AND ISNULL(x.crper,0) != 90 THEN DATEADD(dd,60,CAST(cs.trndat AS DATE) ) 
				 ELSE DATEADD(dd,90,CAST(cs.trndat AS DATE) ) END AS settlementduedate
    INTO	#SG_ceded_paid  
    FROM	AW_SRC.premium_singapore.clm301 AS cl3
			LEFT JOIN AW_SRC.premium_singapore.acm001 AS cs ON cs.trndat >= @startdate AND cs.trnty1 IN ('X','W','Y','Z') 
															AND cs.trnty1 = LEFT(IIF(cl3.acno ='',cl3.trndoc,cl3.accdoc),1)
															AND cs.docno = SUBSTRING(IIF(cl3.acno ='',cl3.trndoc,cl3.accdoc),2,10) 
															AND cs.acno = IIF(cl3.acno ='',cl3.rico,cl3.acno)
			LEFT JOIN AW_SRC.premium_singapore.xmm600 AS x ON x.acno = IIF(cl3.acno ='',cl3.rico,cl3.acno)
    WHERE	cl3.trndat BETWEEN @startdate AND @enddate  
			AND cl3.ramt != 0.00;  
  
  
    UPDATE	rdu  
    SET		rdu.TRANS_REF1 = LEFT(scp.docno,1) + '_' + SUBSTRING(scp.docno,2,10) + '_' + scp.acno,
			rdu.SETTL_DUE_DT = scp.settlementduedate 
    FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu  
			INNER JOIN #SG_ceded_paid AS scp ON scp.ref = rdu.TRANSACTION_REFERENCE COLLATE DATABASE_DEFAULT  
    WHERE	rdu.source_key = 5  
			AND rdu.accounting_period_date = @accounting_period_date  
			AND (rdu.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdu.accounting_period_date, rdu.insert_datetime, @builds_count) = 1 )
			AND (rdu.AUTH_CLM_PD_RI != 0 OR rdu.CEDED_LAE != 0.00)  
			AND ISNULL(rdu.is_procede,0) = 0
	  
	
	
	--Code for delayed docno/trtyri stamping which is causing blank TRANS_REF1 

    IF OBJECT_ID('tempdb.dbo.#SG_ceded_prem') IS NOT NULL  
    DROP TABLE #SG_ceded_prem;  

	SELECT CAST(d.endcnt AS VARCHAR(3)) + '_' + CAST(d.riskgp AS VARCHAR(3)) + '_' + CAST(d.riskno AS VARCHAR(3))+ '_' + CAST(ct.c_enct AS VARCHAR(3)) + '_' + ct.csftq AS TransactionRef2
		,CONCAT( cm.trtyri, '_' ,cm.docri , '_' ,IIF(cm.acno='',cm.rico,cm.acno)) AS TransactionRef1
		,CONCAT(cm.policy , '_' , CAST(cm.rencnt AS VARCHAR(10)) , '_' , d.class ) AS PolicySectionDetailCode
		,cm.rico
	INTO #SG_ceded_prem
	FROM AW_SRC.premium_singapore.uwm200 as cm
		LEFT JOIN AW_SRC.premium_singapore.uwd200 as ct
				ON cm.policy = ct.policy
				AND cm.rencnt = ct.rencnt  AND cm.endcnt = ct.endcnt 
				AND cm.csftq = ct.csftq AND cm.rico = ct.rico
		LEFT JOIN AW_SRC.premium_singapore.uwm120 AS d 
				ON d.policy = ct.policy AND ct.rencnt = ct.rencnt 
				AND d.endcnt = ct.endcnt AND d.riskgp = ct.riskgp AND d.riskno = ct.riskno
	WHERE cm.releas = 1
	AND ISNULL(cm.deleted_flag,0)  = 0
	AND ISNULL(ct.deleted_flag,0)  = 0
	AND cm.trndat BETWEEN @startdate AND @enddate
	AND ct.ripr+ct.ric1+ct.ric2 != 0

	UPDATE  RDU
	SET RDU.TRANS_REF1 = ST.TransactionRef1
	FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu WITH(NOLOCK)
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd WITH(NOLOCK)    ON mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI AS mpr WITH(NOLOCK)        ON mpr.BE_ID = rdu.CEDED_MSTR_PLCY_OID
		INNER JOIN EDW_PREPROD.dbo.MAP_PARTICIPANT_EDW AS mpe                ON mpe.BE_ID = rdu.PART_OID
		LEFT JOIN #SG_ceded_prem st     ON mpd.PLCY_SECT_CD = st.PolicySectionDetailCode COLLATE DATABASE_DEFAULT
										AND rdu.TRANS_REF2 = st.TransactionRef2 COLLATE DATABASE_DEFAULT
										AND IIF(mpr.PLCY_TYPE_CD = 'TTY',mpr.PLCY_CD,mpe.PART_CD) = 'PSG'+st.rico COLLATE DATABASE_DEFAULT
	WHERE    rdu.source_key = @p_source_key
		AND rdu.accounting_period_date = @accounting_period_date
		AND (rdu.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdu.accounting_period_date, rdu.insert_datetime, @builds_count) = 1 )
		AND rdu.GROSS_RI_OID = '486618'
		AND rdu.JRNL_OID = '486656'
		AND ISNULL(rdu.is_procede,0) = 0	

	--Update RSDA reporting currency value for FX Adjustment rows

		UPDATE	rda  
		SET		rda.RPTCURR1  = stg.reporting_currency_rate_1
		FROM	EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT AS rda 
				INNER JOIN EDW_Staging.premium_sg.TDS_Account AS STG ON rda.AuditNumber  = stg.EDW_Audit_Number COLLATE DATABASE_DEFAULT
		WHERE	rda.source_key = 5
				AND rda.accounting_period_date = @accounting_period_date 
				AND (rda.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rda.accounting_period_date, rda.insert_datetime, @builds_count) = 1 )
				AND ISNULL(rda.is_procede,0) = 0
				AND rda.TRANS_REF1 = 'FX GAIN/LOSS ADJ'  
				AND rda.JRNL_OID = '7061342'   
   END  
              
  
     
	  
IF (@p_source_key = 7)  
   -- =============================================  
   -- Description: Linking Claim transactions with the Cash references  
   -- Premium Hong Kong Claims  
   -- =============================================  
   BEGIN  
      
  
    IF OBJECT_ID('tempdb.dbo.#hk_gross_paid') IS NOT NULL  
    DROP TABLE #hk_gross_paid;  
  
    SELECT cl3.claim,  
	LTRIM(RTRIM(cl3.claim)) + '_' + 'GP' + '_' 
	+ LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '_'
    + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '_' + LTRIM(RTRIM(cl3.cpc_cd)) + '_'
    + LTRIM(RTRIM(cl3.trnty1)) + '_'
	+ LTRIM(RTRIM(cl3.branch)) + '_'
	+ LTRIM(RTRIM(cl3.docno)) AS ref,
      ISNULL(cl3.trnty1,'') +'_'+ISNULL(cl3.docno,'') + '_' + IIF(c3.trnty1 IN ('Y','Z'),'', ISNULL(c3.acno,'')) AS TRANSREF1,
	CASE WHEN SUBSTRING(ISNULL(c3.acno,'-9999'),1,1) IN ('A','M','Y','Z') AND x.acno IS NOT NULL AND ISNULL(x.crper,0) != 90 THEN DATEADD(dd,60,CAST(cs.trndat AS DATE) ) 
				 ELSE DATEADD(dd,90,CAST(cs.trndat AS DATE) ) END AS settlementduedate
    INTO #hk_gross_paid
    FROM AW_SRC.premium_hongkong.clm130_delta AS cl3
      LEFT JOIN AW_SRC.premium_hongkong.clm100_delta AS c ON c.claim = cl3.claim
      LEFT JOIN AW_SRC.premium_hongkong.clm200_delta AS c3 ON cl3.docno = c3.docno
												   AND
												   (
													   cl3.trndat = c3.trndat
													   OR cl3.entdat = c3.reldat
												   )
												   AND cl3.trnty1 = c3.trnty1
												   AND c3.archived = 0
	  LEFT JOIN AW_SRC.premium_hongkong.acm001_delta AS cs ON cs.trndat >= @startdate AND cs.trnty1 IN ('X','W','Y','Z') 
																AND cs.trnty1 = cl3.trnty1 
																AND cs.docno = cl3.docno 
																AND IIF(cl3.trnty1 IN ('Y','Z'),'0',cs.acno) = IIF(cl3.trnty1 IN ('Y','Z'),'0', ISNULL(c3.acno,'')) AND cs.archived = 0
	  LEFT JOIN AW_SRC.premium_hongkong.xmm600_delta x ON x.acno = ISNULL(cs.acno,'') AND x.archived = 0
    WHERE cl3.trndat BETWEEN @startdate AND @enddate
	AND c.archived =0
	AND cl3.archived = 0;

    UPDATE rdu
    SET  rdu.TRANS_REF1 = scp.TRANSREF1,
	     rdu.SETTL_DUE_DT = scp.settlementduedate
    FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu
      INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd ON mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
      INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI AS mpr ON mpr.BE_ID = rdu.CEDED_MSTR_PLCY_OID
      INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW AS mce ON mce.BE_ID = rdu.CLM_SECT_OID
      INNER JOIN EDW_PREPROD.cognos.att_orig_curr AS aoc ON aoc.old_be_id = rdu.ORIG_ORIG_CURR_OID AND aoc.end_date = '9999-12-31'
      INNER JOIN #hk_gross_paid AS scp ON scp.ref = rdu.TRANSACTION_REFERENCE COLLATE DATABASE_DEFAULT
    WHERE rdu.source_key = @p_source_key
      AND rdu.accounting_period_date = @accounting_period_date
	  AND (rdu.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdu.accounting_period_date, rdu.insert_datetime, @builds_count) = 1 )
      AND (rdu.AUTH_CLM_PD != 0 OR LAE != 0.00);


    IF OBJECT_ID('tempdb.dbo.#hk_ceded_paid') IS NOT NULL
    DROP TABLE #hk_ceded_paid;

    SELECT	cl3.claim,
			LTRIM(RTRIM(cl3.claim)) + '_' + 'CP' + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '_'
			+ LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '_'
			+ LTRIM(RTRIM(cl3.cpc_cd)) + '_'
			+ LTRIM(RTRIM(cl3.orgtrn)) + '_' + LTRIM(RTRIM(cl3.csftq)) + '_'
			+ LTRIM(RTRIM(cl3.currec)) + '_'
			+ ISNULL(LTRIM(RTRIM(cl3.trndoc)),'') + '_'
			+ LTRIM(RTRIM(cl3.orgdoc)) AS ref,cl3.ramtl,
			cl3.trndoc AS docno,
			cl3.rico AS acno,
			CASE WHEN SUBSTRING(ISNULL(cs.acno,'-9999'),1,1) IN ('A','M','Y','Z') AND x.acno IS NOT NULL AND ISNULL(x.crper,0) != 90 THEN DATEADD(dd,60,CAST(cs.trndat AS DATE) ) 
				 ELSE DATEADD(dd,90,CAST(cs.trndat AS DATE) ) END AS settlementduedate
    INTO	#hk_ceded_paid
    FROM	AW_SRC.premium_hongkong.clm301_delta AS cl3
			LEFT JOIN AW_SRC.premium_hongkong.acm001_delta AS cs ON cs.trndat >= @startdate AND cs.trnty1 IN ('X','W','Y','Z') 
																AND cs.trnty1 = LEFT(cl3.trndoc,1) 
																AND cs.docno = SUBSTRING(cl3.trndoc,2,10)
																AND cs.acno = cl3.rico 
																AND cs.archived = 0
			LEFT JOIN AW_SRC.premium_hongkong.xmm600_delta x ON x.acno = ISNULL(cs.acno,'') AND x.archived = 0
    WHERE	cl3.trndat BETWEEN @startdate AND @enddate
			AND cl3.archived =0;
  
  
    UPDATE rdu  
    SET  rdu.TRANS_REF1 = LEFT(scp.docno,1) + '_' + SUBSTRING(scp.docno,2,10) + '_' + scp.acno,
		 rdu.SETTL_DUE_DT = scp.settlementduedate
    FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu  
      INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd ON mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID  
      INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI AS mpr ON mpr.BE_ID = rdu.CEDED_MSTR_PLCY_OID  
      INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW AS mce ON mce.BE_ID = rdu.CLM_SECT_OID  
      INNER JOIN EDW_PREPROD.cognos.att_orig_curr AS aoc ON aoc.old_be_id = rdu.ORIG_ORIG_CURR_OID AND aoc.end_date = '9999-12-31'  
      INNER JOIN #hk_ceded_paid AS scp ON scp.ref = rdu.TRANSACTION_REFERENCE COLLATE DATABASE_DEFAULT  
    WHERE rdu.source_key = @p_source_key  
      AND rdu.accounting_period_date = @accounting_period_date  
	  AND (rdu.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdu.accounting_period_date, rdu.insert_datetime, @builds_count) = 1 )
      AND (rdu.AUTH_CLM_PD_RI != 0 OR rdu.CEDED_LAE != 0.00)  
	  AND ISNULL(rdu.is_procede,0) = 0
  
   END 
    IF (@p_source_key = 17)  
   -- =============================================  
   -- Description: Linking Claim transactions with the eBao GST - references  
   -- =============================================  
      BEGIN  
   		IF OBJECT_ID('tempdb.dbo.#ebsrc_gross_paid') IS NOT NULL  
		DROP TABLE #ebsrc_gross_paid;  
  
		SELECT CONCAT_WS('-', CAST(CLAIM.claim_no AS VARCHAR), CAST(SUBCLAIM.seq_no AS VARCHAR)) AS CLAIM_CODE,
			   CLAIM.claim_no AS CLM_MST_REF,
				CONCAT_WS('-',CAST('SET' AS VARCHAR),
				              CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR),
							  CAST(SUBCLAIM.object_id AS VARCHAR),
							  CAST(CASE WHEN RESERVE_TYPE.claim_type_code IS NULL
											  OR RESERVE_TYPE.expense_flag IS NULL THEN
											 'NULLVAL'
										 WHEN RESERVE_TYPE.claim_type_code = 'SAL'
											  AND RESERVE_TYPE.expense_flag = 'N' THEN
											 'SAL'
										 WHEN RESERVE_TYPE.claim_type_code = 'SAL'
											  AND RESERVE_TYPE.expense_flag = 'Y' THEN
											 'SALEXP'
										 WHEN RESERVE_TYPE.claim_type_code = 'SUB'
											  AND RESERVE_TYPE.expense_flag = 'N' THEN
											 'SUB'
										 WHEN RESERVE_TYPE.claim_type_code = 'SUB'
											  AND RESERVE_TYPE.expense_flag = 'Y' THEN
											 'SUBEXP'
										 WHEN RESERVE_TYPE.claim_type_code = 'LOS'
											  AND RESERVE_TYPE.expense_flag = 'N' THEN
											 'IND'
										 WHEN RESERVE_TYPE.claim_type_code = 'LOS'
											  AND RESERVE_TYPE.expense_flag = 'Y' THEN
											 'EXP'
										 ELSE
											 'NULLVAL'
									 END AS VARCHAR),
								CAST(SETTLE_ITEM.settle_item_id AS VARCHAR),
								CAST(ITEM.item_id AS VARCHAR)
							) AS ref,
							CASE WHEN [CLAIM].[region_source] = 03 AND [PAYMODE].[pay_mode_code] = 'PAPER_TRANSACTION_CLAIM_FUND' THEN '_TPF'
							     WHEN [CLAIM].[region_source] = 02 AND [PAYMODE].[pay_mode_code] IN ('PAPER_TRANSACTION_MANUAL_CHEQUE','PAPER_TRANSACTION_RECOVERY','PAPER_TRANSACTION_REFUND') THEN '_PTH'
								 WHEN [PAYMODE].[pay_mode_code] = 'PAPER_TRANSACTION_INTERNAL_ADJUSTMENT' THEN '_PIA'								
								 WHEN [PAYMODE].[pay_mode_code] = 'PAPER_TRANSACTION_CREDIT_NOTE' THEN '_CRN'	
								 WHEN [PAYMODE].[pay_mode_code] = 'PAPER_TRANSACTION_DEBIT_NOTE' THEN '_DRN'	
								 END AS TRANS_REF1
		   INTO	#ebsrc_gross_paid  
				FROM AW_SRC.ebao.claim_t_clm_case AS CLAIM
					LEFT JOIN AW_SRC.ebao.claim_t_clm_object AS SUBCLAIM
						ON SUBCLAIM.case_id = CLAIM.case_id
						AND SUBCLAIM.region_source = CLAIM.region_source
					LEFT JOIN AW_SRC.ebao.claim_t_clm_item AS ITEM
						ON ITEM.object_id = SUBCLAIM.object_id
						AND ITEM.region_source = SUBCLAIM.region_source
					INNER JOIN AW_SRC.ebao.claim_t_clm_settle AS SETTLE
						ON SETTLE.case_id = CLAIM.case_id
						AND SETTLE.region_source = CLAIM.region_source
					INNER JOIN AW_SRC.ebao.claim_t_clm_settle_payee AS SETTLE_PAYEE
						ON SETTLE_PAYEE.settle_id = SETTLE.settle_id
						AND SETTLE_PAYEE.region_source = SETTLE.region_source
					INNER JOIN AW_SRC.ebao.claim_t_clm_settle_item AS SETTLE_ITEM
						ON SETTLE_ITEM.settle_payee_id = SETTLE_PAYEE.settle_payee_id
						   AND ITEM.item_id = SETTLE_ITEM.item_id
						   AND ITEM.region_source = SETTLE_ITEM.region_source
					INNER JOIN AW_SRC.ebao.claim_t_clm_reserve_type AS RESERVE_TYPE
						ON RESERVE_TYPE.reserve_type_code = SETTLE_ITEM.reserve_type
						AND RESERVE_TYPE.region_source = SETTLE_ITEM.region_source
					INNER JOIN AW_SRC.ebao.claim_t_clm_payment_type AS PAYMENT_TYPE
						ON PAYMENT_TYPE.payment_type_code = SETTLE_ITEM.payment_type
						AND PAYMENT_TYPE.region_source = SETTLE_ITEM.region_source
					INNER JOIN AW_SRC.ebao.claim_t_pub_pay_mode AS PAYMODE 
						    ON PAYMODE.pay_mode_id = SETTLE_PAYEE.pay_mode
							AND PAYMODE.region_source = SETTLE_PAYEE.region_source	
				WHERE CAST(CLAIM.product_code AS VARCHAR(20)) <> '2020401' --EXCLUDE GENERIC PRODUCT (PRODUCT_TYPE_CODE = 'GNRC') 
				      AND UPPER(SUBCLAIM.status_code) NOT IN ( 'FNOL','REJECT','REJECTED' )
					  AND SUBCLAIM.status_code IS NOT NULL
					  AND ITEM.item_id IS NOT NULL
					 AND (
					      ([CLAIM].[region_source] = 03 AND PAYMODE.pay_mode_code IN( 'PAPER_TRANSACTION_CLAIM_FUND','PAPER_TRANSACTION_CREDIT_NOTE','PAPER_TRANSACTION_DEBIT_NOTE'))--AU				    						
						   OR 
						   ([CLAIM].[region_source] = 02 AND PAYMODE.pay_mode_code IN ('PAPER_TRANSACTION_MANUAL_CHEQUE','PAPER_TRANSACTION_RECOVERY','PAPER_TRANSACTION_REFUND','PAPER_TRANSACTION_INTERNAL_ADJUSTMENT','PAPER_TRANSACTION_CREDIT_NOTE','PAPER_TRANSACTION_DEBIT_NOTE'))--HK
						   OR
						   ([CLAIM].[region_source] = 01 AND PAYMODE.pay_mode_code IN ( 'PAPER_TRANSACTION_INTERNAL_ADJUSTMENT','PAPER_TRANSACTION_CREDIT_NOTE','PAPER_TRANSACTION_DEBIT_NOTE'))--SG INT ADj
						 )
						AND NOT (SETTLE_ITEM.settle_amount = '0.00000000' AND SETTLE_ITEM.local_settle_amount = '0.00000000')
					  AND SETTLE.settlement_no IS NOT NULL					 
					  AND CAST(COALESCE(SETTLE.APPROVE_DATE,SETTLE.SUBMIT_DATE) AS DATE) BETWEEN @startdate AND @enddate
		--GST Rows
		UNION ALL
		SELECT CONCAT_WS('-', CAST(CLAIM.claim_no AS VARCHAR), CAST(SUBCLAIM.seq_no AS VARCHAR)) AS CLAIM_CODE,
			   CLAIM.claim_no AS CLM_MST_REF,
			   CONCAT_WS('-',CAST('SET' AS VARCHAR),
				              CAST(SETTLE_PAYEE.settle_payee_id AS VARCHAR),
							  CAST(SUBCLAIM.object_id AS VARCHAR),
							  CAST(CASE WHEN RESERVE_TYPE.claim_type_code IS NULL
											  OR RESERVE_TYPE.expense_flag IS NULL THEN
											 'NULLVAL'
										 WHEN RESERVE_TYPE.claim_type_code = 'SAL'
											  AND RESERVE_TYPE.expense_flag = 'N' THEN
											 'SAL'
										 WHEN RESERVE_TYPE.claim_type_code = 'SAL'
											  AND RESERVE_TYPE.expense_flag = 'Y' THEN
											 'SALEXP'
										 WHEN RESERVE_TYPE.claim_type_code = 'SUB'
											  AND RESERVE_TYPE.expense_flag = 'N' THEN
											 'SUB'
										 WHEN RESERVE_TYPE.claim_type_code = 'SUB'
											  AND RESERVE_TYPE.expense_flag = 'Y' THEN
											 'SUBEXP'
										 WHEN RESERVE_TYPE.claim_type_code = 'LOS'
											  AND RESERVE_TYPE.expense_flag = 'N' THEN
											 'IND'
										 WHEN RESERVE_TYPE.claim_type_code = 'LOS'
											  AND RESERVE_TYPE.expense_flag = 'Y' THEN
											 'EXP'
										 ELSE
											 'NULLVAL'
									 END AS VARCHAR),
								CAST(SETTLE_ITEM.settle_item_id AS VARCHAR),
								CAST(ITEM.item_id AS VARCHAR),
								CASE WHEN [SETTLE_ITEM].[region_source] = 01 AND [SETTLE_ITEM].[gst_recoverable] <> 0 THEN 'GSTR'
								     WHEN [SETTLE_ITEM].[region_source] = 01 AND [SETTLE_ITEM].[gst_payable] <> 0 THEN 'GSTP'
									 END
							) AS ref,			
							CASE WHEN [PAYMODE].[pay_mode_code] = 'PAPER_TRANSACTION_RECOVERY' THEN '_GSTPAY'							     
								 WHEN [PAYMODE].[pay_mode_code] = 'PAPER_TRANSACTION_INTERNAL_ADJUSTMENT' AND SETTLE.claim_type = 'LOS'  THEN  '_PIA_GSTREC'
								 WHEN [PAYMODE].[pay_mode_code] = 'PAPER_TRANSACTION_INTERNAL_ADJUSTMENT' AND SETTLE.claim_type = 'SAL,SUB' THEN '_PIA_GSTPAY'
								END AS TRANS_REF1
				FROM AW_SRC.ebao.claim_t_clm_case AS CLAIM
					LEFT JOIN AW_SRC.ebao.claim_t_clm_object AS SUBCLAIM
						ON SUBCLAIM.case_id = CLAIM.case_id
						AND SUBCLAIM.region_source = CLAIM.region_source
					LEFT JOIN AW_SRC.ebao.claim_t_clm_item AS ITEM
						ON ITEM.object_id = SUBCLAIM.object_id
						AND ITEM.region_source = SUBCLAIM.region_source
					INNER JOIN AW_SRC.ebao.claim_t_clm_settle AS SETTLE
						ON SETTLE.case_id = CLAIM.case_id
						AND SETTLE.region_source = CLAIM.region_source
					INNER JOIN AW_SRC.ebao.claim_t_clm_settle_payee AS SETTLE_PAYEE
						ON SETTLE_PAYEE.settle_id = SETTLE.settle_id
						AND SETTLE_PAYEE.region_source = SETTLE.region_source
					INNER JOIN AW_SRC.ebao.claim_t_clm_settle_item AS SETTLE_ITEM
						ON SETTLE_ITEM.settle_payee_id = SETTLE_PAYEE.settle_payee_id
						   AND ITEM.item_id = SETTLE_ITEM.item_id
						   AND ITEM.region_source = SETTLE_ITEM.region_source
					INNER JOIN AW_SRC.ebao.claim_t_clm_reserve_type AS RESERVE_TYPE
						ON RESERVE_TYPE.reserve_type_code = SETTLE_ITEM.reserve_type
						AND RESERVE_TYPE.region_source = SETTLE_ITEM.region_source
					INNER JOIN AW_SRC.ebao.claim_t_clm_payment_type AS PAYMENT_TYPE
						ON PAYMENT_TYPE.payment_type_code = SETTLE_ITEM.payment_type
						AND PAYMENT_TYPE.region_source = SETTLE_ITEM.region_source
					INNER JOIN AW_SRC.ebao.claim_t_pub_pay_mode AS PAYMODE 
						    ON PAYMODE.pay_mode_id = SETTLE_PAYEE.pay_mode
							AND PAYMODE.region_source = SETTLE_PAYEE.region_source	
				WHERE CAST(CLAIM.product_code AS VARCHAR(20)) <> '2020401' --EXCLUDE GENERIC PRODUCT (PRODUCT_TYPE_CODE = 'GNRC') 
				AND UPPER(SUBCLAIM.status_code) NOT IN ( 'FNOL','REJECT','REJECTED' )
					  AND SUBCLAIM.status_code IS NOT NULL
					  AND ITEM.item_id IS NOT NULL
					  AND [CLAIM].[region_source] = 01 --SG
					  AND PAYMODE.pay_mode_code IN ( 'PAPER_TRANSACTION_RECOVERY','PAPER_TRANSACTION_INTERNAL_ADJUSTMENT')
					  AND NOT (SETTLE_ITEM.gst_payable = '0.00000000'AND SETTLE_ITEM.gst_recoverable = '0.00000000')--SG GST
					   AND SETTLE.settlement_no IS NOT NULL					 
					  AND CAST(COALESCE(SETTLE.APPROVE_DATE,SETTLE.SUBMIT_DATE)  AS DATE) BETWEEN @startdate AND @enddate;
 


       UPDATE rdu  
    SET  rdu.TRANS_REF1 = CONCAT(rdu.TRANS_REF1,'_TPF' COLLATE DATABASE_DEFAULT)
    FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu  
      INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd ON mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID  
      INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI AS mpr ON mpr.BE_ID = rdu.CEDED_MSTR_PLCY_OID  
      INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW AS mce ON mce.BE_ID = rdu.CLM_SECT_OID  
      INNER JOIN #ebsrc_gross_paid AS scp ON scp.ref = rdu.TRANSACTION_REFERENCE COLLATE DATABASE_DEFAULT  
	  	                                  AND mce.CLM_MSTR_REF = scp.CLM_MST_REF COLLATE DATABASE_DEFAULT  
    WHERE rdu.source_key = @p_source_key  
      AND rdu.accounting_period_date = @accounting_period_date
	  AND (rdu.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdu.accounting_period_date, rdu.insert_datetime, @builds_count) = 1 )
	  AND rdu.GROSS_RI_OID = '486622'
	  AND (rdu.[AUTH_CLM_PD_USD] <> 0)--PAID LOSSES - DIRECT
	  AND ISNULL(rdu.is_procede,0) = 0
	  AND rdu.TRANS_DESC = 'Premium Claim Transaction'
	  AND [rdu].[L01] = 'AOZ' AND rdu.MBU = 'AUC'-- CDP-607 AU Claims Payment	Paper transaction - Claim Fund
	  AND RIGHT(RDU.TRANS_REF1, 4) <> '_TPF';

	  --CDP-307 eBao SG SGT Automation
	UPDATE rdu  
    SET  rdu.TRANS_REF1 = CONCAT(rdu.TRANS_REF1,'_GSTREC' COLLATE DATABASE_DEFAULT)
    FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu  
      INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd ON mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
      INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI AS mpr ON mpr.BE_ID = rdu.CEDED_MSTR_PLCY_OID
      INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW AS mce ON mce.BE_ID = rdu.CLM_SECT_OID
    WHERE rdu.source_key = @p_source_key
      AND rdu.accounting_period_date = @accounting_period_date
	  AND (rdu.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdu.accounting_period_date, rdu.insert_datetime, @builds_count) = 1 )
	  AND rdu.GROSS_RI_OID = '486622'
	  AND (rdu.AUTH_CLM_PD <> 0 OR rdu.LAE <> 0.00)
	  AND ISNULL(rdu.is_procede,0) = 0
	  AND rdu.TRANS_DESC = 'Premium Claim Transaction'
	  AND RIGHT(rdu.TRANSACTION_REFERENCE,4) IN ('GSTP', 'GSTR')
	  AND rdu.L01 = 'ASC'
	  AND RIGHT(RDU.TRANS_REF1, 7) <> '_GSTREC'
	  AND NOT EXISTS (SELECT 1 FROM #ebsrc_gross_paid WHERE [rdu].[TRANSACTION_REFERENCE] = [ref] COLLATE DATABASE_DEFAULT);

	  --CDP-593 EDW Work to identify SG GST Payable transactions (26404)
	UPDATE rdu  
    SET  rdu.TRANS_REF1 = CONCAT(rdu.TRANS_REF1,scp.[TRANS_REF1] COLLATE DATABASE_DEFAULT)
    FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu  
      INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd ON mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
      INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI AS mpr ON mpr.BE_ID = rdu.CEDED_MSTR_PLCY_OID
      INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW AS mce ON mce.BE_ID = rdu.CLM_SECT_OID
	  INNER JOIN #ebsrc_gross_paid AS scp ON scp.ref = rdu.TRANSACTION_REFERENCE COLLATE DATABASE_DEFAULT  
	  	                                  AND mce.CLM_MSTR_REF = scp.CLM_MST_REF COLLATE DATABASE_DEFAULT  
    WHERE rdu.source_key = @p_source_key
      AND rdu.accounting_period_date = @accounting_period_date
	  AND (rdu.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdu.accounting_period_date, rdu.insert_datetime, @builds_count) = 1 )
	  AND rdu.GROSS_RI_OID = '486622'
	  AND (rdu.AUTH_CLM_PD <> 0 OR rdu.LAE <> 0.00)
	  AND ISNULL(rdu.is_procede,0) = 0
	  AND rdu.TRANS_DESC = 'Premium Claim Transaction'
	  AND rdu.L01 IN( 'ASC','AHC')
	  AND(RIGHT(RDU.TRANS_REF1, 7) <> '_GSTPAY' AND RIGHT(RDU.TRANS_REF1, 4) <> '_PIA'AND RIGHT(RDU.TRANS_REF1, 4) <> '_PTH' AND RIGHT(RDU.TRANS_REF1, 7) <> '_GSTREC' AND RIGHT(RDU.TRANS_REF1, 4) <> '_CRN' AND RIGHT(RDU.TRANS_REF1, 4) <> '_DRN');


	 --CDP-607 eBao AU SGT Automation . All GST will be mapped under 50151 irrespective of type
	UPDATE rdu  
    SET  rdu.LAE_USD = rdu.[AUTH_CLM_PD_USD],
	     rdu.[LAE] = rdu.auth_clm_PD,
		 rdu.[AUTH_CLM_PD_USD] = rdu.[LAE_USD],
		 rdu.[AUTH_CLM_PD] = rdu.[LAE],
		 [TXN_TYPE_OID] = '7061404'
    FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING AS rdu  
      INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT AS mpd ON mpd.BE_ID = rdu.DIRECT_MSTR_PLCY_OID
      INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_RI AS mpr ON mpr.BE_ID = rdu.CEDED_MSTR_PLCY_OID
      INNER JOIN EDW_PREPROD.dbo.MAP_CLM_EDW AS mce ON mce.BE_ID = rdu.CLM_SECT_OID
    WHERE rdu.source_key = @p_source_key
      AND rdu.accounting_period_date = @accounting_period_date
	  AND (rdu.insert_datetime >= @build_start_datetime OR ETL.build.CanProcessFutureTransaction(rdu.accounting_period_date, rdu.insert_datetime, @builds_count) = 1 )
	  AND rdu.GROSS_RI_OID = '486622'
	  AND rdu.AUTH_CLM_PD != 0 AND rdu.LAE = 0.00
	  AND ISNULL(rdu.is_procede,0) = 0
	  AND rdu.TRANS_DESC = 'Premium Claim Transaction'
	  AND RIGHT(rdu.TRANSACTION_REFERENCE,4) IN ('GSTP', 'GSTR')
	  AND rdu.L01 = 'AOZ' AND rdu.MBU = 'AUC';
   END
   
    
        /*Gather info for etl_controller*/  
  
        SET @vn_rows_processed = ROWCOUNT_BIG();  
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;  
        SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id,  
                                            @vn_max_event_id  
                                        );  
  
        SELECT @vdt_data_datetime =  
        (  
            SELECT sql_date FROM ETL.dbo.day WHERE today = 1  
        );  
  
        /*Update etl_controller:*/  
  
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,  
            @pn_rows_processed = @vn_rows_processed,  
            @pdt_data_datetime = @vdt_data_datetime,  
            @pdt_process_start_datetime = @vdt_process_start_datetime,  
            @pdt_process_end_datetime = @vdt_process_end_datetime,  
            @pn_error_number = @vn_error,  
            @ps_comment = NULL,  
            @pn_max_processed_event_id = @vn_max_event_id;  
  
        COMMIT TRANSACTION;  
  
    END TRY  
    BEGIN CATCH  
  
        IF @@TRANCOUNT > 0  
        BEGIN  
            ROLLBACK TRANSACTION;  
        END;  
  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;  
  
        SET @vs_user_message  
            = 'Error: Loading RS_DIRECT_CLAIM_IN between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '  
              + CAST(@vn_max_event_id AS VARCHAR) + '.';  
  
        /*Update etl_controller:*/  
  
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,  
            @pn_rows_processed = @vn_rows_processed,  
            @pdt_process_start_datetime = @vdt_process_start_datetime,  
            @pdt_data_datetime = @vdt_data_datetime,  
            @pdt_process_end_datetime = @vdt_process_end_datetime,  
            @pn_error_number = @vn_error,  
            @ps_comment = @vs_user_message,  
            @pn_max_processed_event_id = @vn_max_event_id;  
  
        /*Log error in error_log table */  
  
        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,  
            @object_name = @vs_object_name,  
            @user_message = @vs_user_message,  
            @status = 0,  
            @remedy = 'Contact EDW team';  
  
        /*Raise error to SQL Agent*/  
  
        SET @vs_user_message = ERROR_MESSAGE();  
        SET @vn_error_severity = ERROR_SEVERITY();  
        SET @vn_error_state = ERROR_STATE();  
  
        RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);  
  
    END CATCH;
