-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_additional_tds_claims_fields


CREATE PROCEDURE premium_hk.usp_load_additional_tds_claims_fields
AS

    SET NOCOUNT ON;
	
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;


    BEGIN TRY 



		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM HONG KONG';
	
	  	--HK post acquisition claims to be loaded--
    IF OBJECT_ID('tempdb.dbo.#clmentry') IS NOT NULL
        DROP TABLE #clmentry;


    SELECT DISTINCT
           c.claim,
           c.policy,
           c.rencnt
    INTO #clmentry
    FROM AW_SRC.premium_hongkong.clm100_delta AS c     
    WHERE EXISTS(
            SELECT 1 FROM EDW_Staging.premium_hk.policy_postacquisition AS pp
			WHERE pp.policy = c.policy
			AND pp.rencnt = c.rencnt
          )
	AND c.archived = 0	;
	 CREATE INDEX temp ON #clmentry (claim);

	  --create gross reserve dataset to handle multiple/distinct txns with same attributes
	  IF OBJECT_ID('tempdb.dbo.#gross_reserves') IS NOT NULL
        DROP TABLE #gross_reserves;

   SELECT gr.claim,
           gr.clitem,
           gr.clmant,
           gr.cpc_cd,
           gr.entdat,
           gr.entid,
           gr.enttim,
           SUM(gr.res) AS res,
           gr.trndat,
           SUM(gr.res_r) AS res_r
    INTO #gross_reserves
    FROM AW_SRC.premium_hongkong.clm131_delta AS gr
        INNER JOIN #CLMENTRY ce
            ON ce.claim = gr.claim
	WHERE gr.archived = 0
    GROUP BY gr.claim,
             gr.clitem,
             gr.clmant,
             gr.cpc_cd,
             gr.entdat,
             gr.entid,
             gr.enttim,
             gr.trndat;


    CREATE INDEX TMP_GROSS_RESERVES
    ON #gross_reserves (claim,clitem,clmant);


	 --dataset for Ceded reserves based on the Gross reserves and the participant allocation--
    IF OBJECT_ID('tempdb.dbo.#ceded_reserves') IS NOT NULL
        DROP TABLE #ceded_reserves;

	    SELECT cr.claim,
			   'F'  AS csftq,
               cr.rico,
               (cr.risi_p / 100) AS risi_p,
               cr.vcount,
               CAST(cr.entdat AS DATE) AS start_date,
               CAST(NULL AS DATE) AS end_date,		
              RANK() OVER (PARTITION BY cr.claim, cr.csftq, cr.rico ORDER BY cr.entdat DESC) AS is_current,
			  RANK() OVER (PARTITION BY cr.claim, cr.csftq, cr.rico,cr.entdat ORDER BY cr.vcount DESC) AS is_latest
	    INTO #ceded_reserves
        FROM AW_SRC.premium_hongkong.clm300_delta AS cr
		WHERE cr.archived =0
		AND EXISTS (SELECT 1 FROM #clmentry c WHERE c.claim = cr.claim)
		AND cr.rico NOT IN ('0137605','0434698','BR00388','BR00399','0300740','BR01039')---Excluse co ins
		AND NOT EXISTS (SELECT 1 FROM DM_DataStandard.premium.TreatyParticipantMapStatic AS tpms WHERE tpms.TreatyCode = cr.rico AND tpms.source_key = 7		)
		AND NOT EXISTS (SELECT 1 FROM DM_DataStandard.premium.TreatyParticipantMapStatic AS tpms WHERE tpms.ParticipantCode = cr.rico AND tpms.source_key = 7		)
		
         UNION ALL

		 SELECT cr.claim,
			   'W' AS csftq,
               cr.rico,
               (cr.risi_p / 100) AS risi_p,
               cr.vcount,
               CAST(cr.entdat AS DATE) AS start_date,
               CAST(NULL AS DATE) AS end_date,
              RANK() OVER (PARTITION BY cr.claim, cr.csftq, cr.rico ORDER BY cr.entdat DESC  ) AS is_current,
			  RANK() OVER (PARTITION BY cr.claim, cr.csftq, cr.rico,cr.entdat ORDER BY cr.vcount DESC) AS is_latest
        FROM AW_SRC.premium_hongkong.clm300_delta AS cr
		WHERE cr.archived =0
		AND EXISTS (SELECT 1 FROM DM_DataStandard.premium.TreatyParticipantMapStatic AS tpms WHERE tpms.TreatyCode = cr.rico AND tpms.source_key = 7		)
		AND EXISTS (SELECT 1 FROM #clmentry c WHERE c.claim = cr.claim)
		
		;
		UPDATE  cur
		SET		cur.end_date =	ISNULL(DATEADD(dd, -1, prev.start_date),'9999-12-31')
		FROM    #ceded_reserves cur
				LEFT JOIN #ceded_reserves prev ON cur.claim = prev.claim
													AND cur.csftq = prev.csftq
													AND cur.rico = prev.rico
													AND cur.is_current = prev.is_current +1;
	   CREATE INDEX tempcr ON #ceded_reserves (claim,rico,start_date,end_date);


	   IF OBJECT_ID('tempdb.dbo.#coinsurance_reserves') IS NOT NULL
        DROP TABLE #coinsurance_reserves;


		SELECT  DISTINCT cr.claim ,
				cr.csftq,
				SUM(cr.risi_p/100) OVER(PARTITION BY cr.claim,cr.csftq,cr.entdat,cr.vcount) AS coins_per ,
				CAST(cr.entdat AS DATE) AS start_date,
				CAST(NULL AS DATE) AS end_date,
				RANK() OVER ( PARTITION BY cr.claim,cr.csftq ORDER BY cr.entdat,cr.vcount  ) AS is_current
	    INTO #coinsurance_reserves 
		FROM    AW_SRC.premium_hongkong.clm300_delta AS cr
		WHERE   EXISTS (SELECT 1 FROM #clmentry c WHERE c.claim = cr.claim)
				AND cr.rico IN ('0137605','0434698','BR00388','BR00399','0300740','BR01039')
				AND cr.archived = 0;

		
		UPDATE  #coinsurance_reserves
		SET		start_date ='1991-01-01'
		WHERE is_current = 1 ;    

		UPDATE  cur
		SET		cur.end_date =	ISNULL(DATEADD(dd, -1, nxt.start_date),'9999-12-31')
		FROM    #coinsurance_reserves cur
				LEFT JOIN #coinsurance_reserves nxt ON cur.claim = nxt.claim
													AND cur.csftq = nxt.csftq
													--AND cr1.rico = cr.rico
													AND cur.is_current = nxt.is_current-1;

	   TRUNCATE TABLE EDW_Staging.premium_hk.additional_tds_claims_fields;

        BEGIN TRANSACTION; 
			
 

	   INSERT  INTO EDW_Staging.premium_hk.additional_tds_claims_fields 
	   ------ GROSS PAYMENTS --------
                ( CLM_CD ,
                  SEC_CD ,
                  CLM_TRN_HDR_CD ,
                  PAYMENTTYPECODE ,
                  PAYMENTTYPEDESC ,
                  RECOVERFROMNAME ,
                  SUBROGATIONEXPIRYDATE ,
                  SUBROGATIONSTATUS ,
                  RECOVERAMOUNTRESERVE ,
                  RECOVERYAMOUNT ,
                  XOL_TO_BE_RECOVERED ,
				  Claimtypecode,
				  claimtypedesc,
				  source_key
                )
                SELECT  CLM_CD ,
                        SEC_CD ,
                        CLM_TRN_HDR_CD ,
                        PAYMENTTYPECODE ,
                        PAYMENTTYPEDESC ,
                        RECOVERFROMNAME ,
                        SUBROGATIONEXPIRYDATE ,
                        SUBROGATIONSTATUS ,
                        RECOVERAMOUNTRESERVE ,
                        RECOVERYAMOUNT ,
                        XOL_TO_BE_RECOVERED ,
					      Claimtypecode,
				          claimtypedesc,
						@source_key
                FROM    ( SELECT DISTINCT
                                    CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2))),' '),'X') AS CLM_CD,
                                CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2))),' '),'X')
								  + '_'+ CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem))) AS SEC_CD,
			
								    LTRIM(RTRIM(cl3.claim)) + '_' + 'P' + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '_'
									+ LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '_' + LTRIM(RTRIM(cl3.cpc_cd)) + '_'
									+ LTRIM(RTRIM(cl3.trnty1)) + '_' + LTRIM(RTRIM(cl3.branch)) + '_' + LTRIM(RTRIM(cl3.docno)) AS CLM_TRN_HDR_CD,
           
                                    CL3.patycd AS PAYMENTTYPECODE ,
                                    SYM.itmdes AS PAYMENTTYPEDESC ,
                                    '-9999' AS RECOVERFROMNAME ,
                                    '1900-01-01' AS SUBROGATIONEXPIRYDATE ,
                                    '-9999' AS SUBROGATIONSTATUS ,
                                    0.00 AS RECOVERAMOUNTRESERVE ,
                                    0.00 AS RECOVERYAMOUNT ,
                                    0.00 AS XOL_TO_BE_RECOVERED,
								    cl3.cpc_cd AS Claimtypecode,
				                     xm.cpc_ld AS claimtypedesc
                         FROM AW_SRC.premium_hongkong.clm130_delta AS cl3
								INNER JOIN AW_SRC.premium_hongkong.clm100_delta AS c ON c.claim = cl3.claim    
								INNER JOIN AW_SRC.premium_hongkong.clm120_delta AS ci ON ci.clmant = cl3.clmant
																		   AND ci.clitem = cl3.clitem
																		   AND ci.claim = cl3.claim
                                    --LEFT JOIN AW_SRC.premium_hongkong.uwm130 RISK ON C.policy = RISK.policy
                                    --                          AND C.endcnt = RISK.endcnt
                                    --                          AND C.riskgp = RISK.riskgp
                                    --                          AND C.riskno = RISK.riskno
                                    --                          AND ci.itemno = RISK.itemno
									LEFT JOIN #coinsurance_reserves AS co_ins ON co_ins.claim = cl3.claim 
											   AND c.class IN ('VCC','VCR','VCTL','VCTN','VCTU') 
   											   AND cl3.trndat BETWEEN co_ins.start_date AND co_ins.end_date
                                    LEFT JOIN AW_SRC.premium_hongkong.sym100 SYM ON CL3.patycd = SYM.itmcod AND tabcod = 'U078'
									LEFT JOIN AW_SRC.premium_hongkong.xmm070 xm ON cl3.cpc_cd = xm.cpc_cd AND c.class = xm.class 
                          WHERE    cl3.net_d <> 0.00
						  AND ISNULL(cl3.releas, 0) = 1		  
						  AND EXISTS (SELECT 1 FROM  #CLMENTRY ce WHERE  ce.claim = c.claim)
						  AND c.archived = 0
						  AND ci.archived = 0
						  AND cl3.archived = 0
		   
                          UNION 
---- REVERSAL RESERVES (GROSS)----
                          SELECT DISTINCT
                                      CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2))),' '),'X') AS CLM_CD,
                                CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2))),' '),'X')
								  + '_'+ CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem))) AS SEC_CD,
                                     LTRIM(RTRIM(cl3.claim)) + '_' + 'R' + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '_'
									+ LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '_' + LTRIM(RTRIM(cl3.cpc_cd)) + '_'
									+ LTRIM(RTRIM(cl3.trnty1)) + '_' + LTRIM(RTRIM(cl3.branch)) + '_' + LTRIM(RTRIM(cl3.docno)) AS CLM_TRN_HDR_CD,
                                    CL3.patycd AS PAYTYCD ,
                                    SYM.itmdes AS PAY_TYPE_DESC ,
                                    '-9999' AS RECOVERFROMNAME ,
                                    '1900-01-01' AS SUBROGATIONEXPIRYDATE ,
                                    '-9999' AS SUBROGATIONSTATUS ,
                                    0.00 AS RECOVERAMOUNTRESERVE ,
                                    0.00 AS RECOVERYAMOUNT ,
                                    0.00 AS XOL_TO_BE_RECOVERED,
							       cl3.cpc_cd AS Claimtypecode,
				                   xm.cpc_ld AS claimtypedesc
                          FROM      AW_SRC.premium_hongkong.clm130_delta AS cl3
									INNER JOIN AW_SRC.premium_hongkong.clm100_delta AS c ON c.claim = cl3.claim
									INNER JOIN AW_SRC.premium_hongkong.clm120_delta AS ci ON ci.clmant = cl3.clmant
																				   AND ci.clitem = cl3.clitem
																				   AND ci.claim = cl3.claim
                                    --LEFT JOIN AW_SRC.premium_hongkong.uwm130 RISK ON C.policy = RISK.policy
                                    --                          AND C.endcnt = RISK.endcnt
                                    --                          AND C.riskgp = RISK.riskgp
                                    --                          AND C.riskno = RISK.riskno
                                    --                          AND CI.itemno = RISK.itemno
                                    LEFT JOIN #coinsurance_reserves AS co_ins	ON co_ins.claim = cl3.claim 
										   AND c.class IN ('VCC','VCR','VCTL','VCTN','VCTU') 
   										   AND cl3.trndat BETWEEN co_ins.start_date AND co_ins.end_date
                                    LEFT JOIN AW_SRC.premium_hongkong.sym100 SYM ON CL3.patycd = SYM.itmcod AND  tabcod = 'U078' 
								   LEFT JOIN AW_SRC.premium_hongkong.xmm070 xm ON cl3.cpc_cd = xm.cpc_cd AND c.class = xm.class
                          WHERE cl3.net_d <> 0.00
						  AND ISNULL(cl3.releas, 0) = 1
						  AND EXISTS (SELECT 1 FROM  #CLMENTRY ce WHERE  ce.claim = c.claim)
						  AND c.archived = 0
						  AND ci.archived = 0
						  AND cl3.archived = 0				

						  ---------------------------------------- GROSS RESERVES------------------------------
                          UNION
                          SELECT DISTINCT
                                      CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2))),' '),'X') AS CLM_CD,
                                CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2))),' '),'X')
								  + '_'+ CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem))) AS SEC_CD,
							   CASE
							   WHEN cr.trndat IS NULL THEN
								   '-9999'
							   ELSE
								   LTRIM(RTRIM(cr.claim)) + '_' + 'GR' + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant))) + '_'
								   + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem))) + '_' + LTRIM(RTRIM(cr.cpc_cd)) + '_'
								   + LTRIM(RTRIM(c.branch)) + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(40), cr.trndat, 112))) + '_'
								   + LTRIM(RTRIM(REPLACE(cr.enttim, ':', '')))
						   END AS CLM_TRN_HDR_CD,
                                    'UNCODED' AS PAYMENTTYPECODE ,
                                    'UNCODED' AS PAYMENTTYPEDESC ,
                                    '-9999' AS RECOVERFROMNAME ,
                                    '1900-01-01' AS SUBROGATIONEXPIRYDATE ,
                                    '-9999' AS SUBROGATIONSTATUS ,
                                    0.00 AS RECOVERAMOUNTRESERVE ,
                                    0.00 AS RECOVERYAMOUNT ,
                                    0.00 AS XOL_TO_BE_RECOVERED,
								   cr.cpc_cd AS Claimtypecode,
				                   xm.cpc_ld AS claimtypedesc
                          FROM      #gross_reserves cr
									INNER JOIN AW_SRC.premium_hongkong.clm100_delta AS c ON c.claim = cr.claim
									INNER JOIN AW_SRC.premium_hongkong.clm120_delta AS ci ON ci.claim = cr.claim
																			   AND ci.clmant = cr.clmant
																			   AND ci.clitem = cr.clitem
								    --LEFT JOIN AW_SRC.premium_hongkong.uwm130 RISK ON C.policy = RISK.policy
            --                                                  AND C.endcnt = RISK.endcnt
            --                                                  AND C.riskgp = RISK.riskgp
            --                                                  AND C.riskno = RISK.riskno
            --                                                  AND CI.itemno = RISK.itemno
			                         LEFT JOIN #coinsurance_reserves AS co_ins ON co_ins.claim = cr.claim 
											   AND c.class IN ('VCC','VCR','VCTL','VCTN','VCTU') 
   											   AND cr.trndat BETWEEN co_ins.start_date AND co_ins.end_date
                                   LEFT JOIN AW_SRC.premium_hongkong.xmm070 xm ON cr.cpc_cd = xm.cpc_cd AND c.class = xm.class
                          WHERE  (
									  cr.res_r != 0.00
									  OR res != 0.00
								  )
								AND EXISTS (SELECT 1 FROM  #CLMENTRY ce WHERE  ce.claim = c.claim)
								 AND c.archived = 0
								 AND ci.archived = 0
	
					                        UNION    
----------------------CEDED PAYMENTS---------------------
                          SELECT  DISTINCT
                                      CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2))),' '),'X') AS CLM_CD,
                                CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2))),' '),'X')
								  + '_'+ CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem))) AS SEC_CD,
                                 LTRIM(RTRIM(cl3.claim)) + '_' + 'CP' + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '_'
							   + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '_' + LTRIM(RTRIM(cl3.cpc_cd)) + '_'
							   + LTRIM(RTRIM(cl3.orgtrn)) + '_' + LTRIM(RTRIM(cl3.csftq)) + '_' 
							   + LTRIM(RTRIM(cl3.currec)) + '_' + ISNULL(LTRIM(RTRIM(cl3.trndoc)),'') + '_' + LTRIM(RTRIM(cl3.orgdoc)) AS CLM_TRN_HDR_CD,
                                    'UNCODED' AS PAYMENTTYPECODE ,
                                    'UNCODED' AS PAYMENTTYPEDESC ,
                                    '-9999' AS RECOVERFROMNAME ,
                                    '1900-01-01' AS SUBROGATIONEXPIRYDATE ,
                                    '-9999' AS SUBROGATIONSTATUS ,
                                    0.00 AS RECOVERAMOUNTRESERVE ,
                                    0.00 AS RECOVERYAMOUNT ,
                                    0.00 AS XOL_TO_BE_RECOVERED,
								   cl3.cpc_cd AS Claimtypecode,
				                   xm.cpc_ld AS claimtypedesc
                          FROM   AW_SRC.premium_hongkong.clm301_delta AS cl3
								INNER JOIN AW_SRC.premium_hongkong.clm100_delta AS c ON c.claim = cl3.claim    
								INNER JOIN AW_SRC.premium_hongkong.clm120_delta AS ci ON ci.clmant = cl3.clmant
																		   AND ci.clitem = cl3.clitem
																		   AND ci.claim = cl3.claim
								--LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic tty ON tty.TreatyCode = cl3.rico
								--									  AND tty.source_key = @source_key
								LEFT JOIN AW_SRC.premium_hongkong.xmm070 xm ON cl3.cpc_cd = xm.cpc_cd AND c.class = xm.class
                          WHERE EXISTS (SELECT 1 FROM  #CLMENTRY ce WHERE  ce.claim = c.claim)
							    AND EXISTS (SELECT 1 FROM  #ceded_reserves cr WHERE  cr.rico= cl3.rico)
								 AND c.archived = 0
								  AND ci.archived = 0
								  AND cl3.archived = 0
								   AND cl3.ramt != 0.00
						 
			         UNION 
--------------------------------------------------------------------------REVERSAL RESERVES(CEDED)---------------------------------------------------------------------------------------------
                          SELECT  DISTINCT
                                      CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2))),' '),'X') AS CLM_CD,
                                CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2))),' '),'X')
								  + '_'+ CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem))) AS SEC_CD,
                              LTRIM(RTRIM(cl3.claim)) + '_' + 'CPR' + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clmant))) + '_'
							   + LTRIM(RTRIM(CONVERT(VARCHAR(10), cl3.clitem))) + '_' + LTRIM(RTRIM(cl3.cpc_cd)) + '_'
							   + LTRIM(RTRIM(cl3.trnty1)) + '_' + LTRIM(RTRIM(cl3.branch)) + '_' + ISNULL(LTRIM(RTRIM(cl3.docno)),'') AS CLM_TRN_HDR_CD,
                                    'UNCODED' AS PAYMENTTYPECODE ,
                                    'UNCODED' AS PAYMENTTYPEDESC ,
                                    '-9999' AS RECOVERFROMNAME ,
                                    '1900-01-01' AS SUBROGATIONEXPIRYDATE ,
                                    '-9999' AS SUBROGATIONSTATUS ,
                                    0.00 AS RECOVERAMOUNTRESERVE ,
                                    0.00 AS RECOVERYAMOUNT ,
                                    0.00 AS XOL_TO_BE_RECOVERED,
								   cl3.cpc_cd AS Claimtypecode,
				                   xm.cpc_ld AS claimtypedesc
                         FROM AW_SRC.premium_hongkong.clm130_delta AS cl3
								INNER JOIN AW_SRC.premium_hongkong.clm100_delta AS c ON c.claim = cl3.claim    
								INNER JOIN AW_SRC.premium_hongkong.clm120_delta AS ci ON ci.clmant = cl3.clmant
																		   AND ci.clitem = cl3.clitem
																		   AND ci.claim = cl3.claim
								INNER JOIN #ceded_reserves AS ced ON ced.claim = cl3.claim 
   																	   AND cl3.trndat BETWEEN ced.start_date AND ced.end_date
								--LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic tty ON tty.TreatyCode = ced.rico
								--															  AND tty.source_key = @source_key
							    LEFT JOIN AW_SRC.premium_hongkong.xmm070 xm ON cl3.cpc_cd = xm.cpc_cd AND c.class = xm.class
							WHERE ISNULL(cl3.releas, 0) = 1	
							AND EXISTS (SELECT 1 FROM  #CLMENTRY ce WHERE  ce.claim = c.claim)
								  AND c.archived = 0
								  AND ci.archived = 0
								  AND cl3.archived = 0
								  AND cl3.netr_d != 0.00
								  AND ced.risi_p <> 0.0
								  AND ced.is_latest = 1
	                     
					UNION 
			 -----------------------------------------------------CEDED RESERVES---------------------------------------------------------------------------------
                          SELECT  DISTINCT
                                      CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2))),' '),'X') AS CLM_CD,
                                CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '_'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clmant)))
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss))),' '),'X')
                                  + '_'
                                  + ISNULL(NULLIF(CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.loss2))),' '),'X')
								  + '_'+ CONVERT(VARCHAR(10), LTRIM(RTRIM(ci.clitem))) AS SEC_CD,
                                    LTRIM(RTRIM(cr.claim)) + '_' + 'CR' + '_' + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clmant))) + '_'
								   + LTRIM(RTRIM(CONVERT(VARCHAR(10), cr.clitem))) + ced.csftq + '_'
								   + ISNULL(ced.rico, '-9999') --new inclusion to header code
								   + '_' + LTRIM(RTRIM(cr.cpc_cd)) + '_' + LTRIM(RTRIM(c.branch)) + '_'
								   + LTRIM(RTRIM(CONVERT(VARCHAR(40), cr.trndat, 112))) --+ '_' + LTRIM(RTRIM(REPLACE(cr.reltim, ':', '')))
								   + '_' + LTRIM(RTRIM(REPLACE(cr.enttim, ':', ''))) AS CLM_TRN_HDR_CD,
                                    'UNCODED' AS PAYMENTTYPECODE ,
                                    'UNCODED' AS PAYMENTTYPEDESC ,
                                    '-9999' AS RECOVERFROMNAME ,
                                    '1900-01-01' AS SUBROGATIONEXPIRYDATE ,
                                    '-9999' AS SUBROGATIONSTATUS ,
                                    0.00 AS RECOVERAMOUNTRESERVE ,
                                    0.00 AS RECOVERYAMOUNT ,
                                    0.00 AS XOL_TO_BE_RECOVERED,
									cr.cpc_cd AS Claimtypecode,
				                    xm.cpc_ld AS claimtypedesc
                   FROM    #gross_reserves cr
							INNER JOIN AW_SRC.premium_hongkong.clm100_delta AS c ON c.claim = cr.claim
							INNER JOIN AW_SRC.premium_hongkong.clm120_delta AS ci ON ci.claim = cr.claim
																	   AND ci.clmant = cr.clmant
																	   AND ci.clitem = cr.clitem
							INNER JOIN #ceded_reserves ced ON cr.claim = ced.claim 
															AND cr.trndat BETWEEN ced.start_date AND ced.end_date
							--LEFT JOIN DM_DataStandard.premium.TreatyParticipantMapStatic tty ON tty.TreatyCode = ced.rico
							--								AND tty.source_key = 7
						    LEFT JOIN AW_SRC.premium_hongkong.xmm070 xm ON cr.cpc_cd = xm.cpc_cd AND c.class = xm.class
						WHERE (
								  cr.res_r != 0.00
								  OR res != 0.00
							  )
						 AND c.archived = 0
						 AND ci.archived = 0
						 AND ced.risi_p <> 0.0
						 AND ced.is_latest = 1
			) AS a;

        SET @vn_rows_processed = ROWCOUNT_BIG();

        
	
				
		/*Gather info for etl_controller*/
			
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	

