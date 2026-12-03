-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_stg_Claim_Premium_SG

/*****************************************************************************************************************************
**		Name:	dbo.usp_load_stg_Claim_Premium_SG
----------------------------------------------------------------------------
**		Date:		Author:			Description:
**		----------	------------	---------------------------------------
		2020-June-15  Kanagavel A     Commented out open and reopen code for allowing latest claim status change
******************************************************************************************************************************/

CREATE PROCEDURE  [dbo].[usp_load_stg_Claim_Premium_SG]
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

        BEGIN TRANSACTION; 
        
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM SINGAPORE';

		DECLARE @days_tostage INT;
        SELECT  @days_tostage = control_value_int
        FROM    EDW_PREPROD.edw2.build_control
        WHERE   control_name = 'premium_days_to_stage';

        
        DELETE  EDW_Staging.dbo.STG_CLM_CBE_Claim_premium
        WHERE   source_key = @source_key; 

        /************Stage only post acquisition Claims i.e. 2015/04************/
		IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('TEMPDB.DBO.#pa_claims') )
            DROP TABLE #pa_claims;

            SELECT  DISTINCT
                    c.claim ,
                    c.policy ,
                    c.rencnt ,
					r.class ,
					r.prfcde
			INTO	#pa_claims
            FROM    AW_SRC.premium_singapore.clm100 c
                    LEFT JOIN AW_SRC.premium_singapore.uwm120 r ON r.policy = c.policy AND r.rencnt = c.rencnt AND r.endcnt = c.endcnt AND r.riskgp = c.riskgp AND r.riskno = c.riskno
            WHERE    
					(CAST(c.entdat AS DATE) >= '2015-04-01' AND c.entdat >= DATEADD(day,-@days_tostage, GETDATE()) )
                    OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm130 gp where c.claim = gp.claim AND CAST(ISNULL(gp.trndat,gp.entdat) AS DATE) >= '2015-04-01' AND CAST(ISNULL(gp.trndat,gp.entdat) AS DATE) >= DATEADD(day,-@days_tostage, GETDATE() ))
					OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm131 gr where c.claim = gr.claim AND CAST(ISNULL(gr.trndat,gr.entdat) AS DATE) >= '2015-04-01' AND CAST(ISNULL(gr.trndat,gr.entdat) AS DATE) >= DATEADD(day,-@days_tostage, GETDATE() ))
					OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm301 cp where c.claim = cp.claim AND CAST(ISNULL(cp.trndat,cp.entdat) AS DATE) >= '2015-04-01' AND CAST(ISNULL(cp.trndat,cp.entdat) AS DATE) >= DATEADD(day,-@days_tostage, GETDATE() ))
					OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm300 cr where c.claim = cr.claim AND CAST(cr.entdat AS DATE) >= '2015-04-01' AND CAST(cr.entdat AS DATE) >= DATEADD(day,-@days_tostage, GETDATE() ))

		CREATE INDEX TEMP ON #pa_claims (claim); 

		/************Stage Open and Reopened Claims(older ones too)************/
		;WITH open_claims AS 
		(
			SELECT	cs.claim, cs.clstat, cs.is_latest
			FROM 
					(
					SELECT	c.claim,
							c.clstat,
							RANK() OVER (PARTITION BY c.claim ORDER BY c.entdat DESC, c.enttim DESC	) AS is_latest
					FROM	AW_SRC.premium_singapore.Clm102 c
							INNER JOIN AW_SRC.premium_singapore.clm100 c2 ON c2.claim = c.claim
					WHERE	c2.branch = 'SB'
							AND c2.polonf = 'Y' --Premium System Claim
							AND (c.entdat >= DATEADD(day,-@days_tostage, GETDATE())
								OR
								c2.revdat >= DATEADD(day,-@days_tostage, GETDATE())
								) 
					) cs
			WHERE	cs.is_latest=1
					--AND cs.clstat IN ('O','R')
		)

		INSERT INTO #pa_claims(claim, policy, rencnt, class, prfcde)
		SELECT  DISTINCT  
				c.claim ,
				c.policy ,  
                c.rencnt ,
				r.class ,
				r.prfcde
		FROM    AW_SRC.premium_singapore.clm100 c  
				INNER JOIN open_claims oc ON oc.claim = c.claim
				LEFT JOIN AW_SRC.premium_singapore.uwm120 r ON r.policy = c.policy AND r.rencnt = c.rencnt AND r.endcnt = c.endcnt AND r.riskgp = c.riskgp AND r.riskno = c.riskno
		WHERE	
				NOT EXISTS (SELECT 1 FROM #pa_claims pa WHERE pa.claim = c.claim)

		/************Fetch Catastrophe Codes************/
		IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('TEMPDB.DBO.#CATCLAIM') )
            DROP TABLE #CATCLAIM;

        SELECT  claim ,
                sval
        INTO    #CATCLAIM
        FROM    ( SELECT    CLM.claim ,
                            SUBSTRING(CLM.sval20,
                                      CHARINDEX('062', CLM.styp20, 1), 4) AS sval
                  FROM      AW_SRC.premium_singapore.clm100 CLM
							INNER JOIN #pa_claims pa ON pa.claim = CLM.claim
                  WHERE     CHARINDEX('062', CLM.styp20) >= 1
                            AND SUBSTRING(CLM.sval20,
                                          CHARINDEX('062', CLM.styp20, 1), 4) <> '0001'
                ) a;
		/************Fetch Claim Status Codes************/
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('TEMPDB.DBO.#CLMENTRY') )
            DROP TABLE #CLMENTRY;

        SELECT  claim ,
                clstat ,
                entdat ,
                entid ,
                enttim ,
                stcaus ,
                stdat
        INTO    #CLMENTRY
        FROM    ( 	SELECT	   cs.claim ,
                               clstat ,
                               entdat ,
                               entid ,
                               enttim ,
                               stcaus ,
                               stdat ,
							   CAST(CONVERT(VARCHAR(10),stdat,120) + ' ' + CAST(enttim AS VARCHAR(20)) AS DATETIME) AS timedate,
                               RANK() OVER ( PARTITION BY cs.claim ORDER BY CAST(CONVERT(VARCHAR(10),stdat,120) + ' ' + CAST(enttim AS VARCHAR(20)) AS DATETIME) DESC) AS RNK
                        FROM   AW_SRC.premium_singapore.Clm102 cs
							   INNER JOIN #pa_claims ON #pa_claims.claim = cs.claim 
				  
                ) A
        WHERE   A.RNK = 1;

  IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('TEMPDB.DBO.#CLMSUBR') )
            DROP TABLE #CLMSUBR;

SELECT  CLM_CD ,
        SUBR_CD
INTO    #CLMSUBR
FROM    ( SELECT DISTINCT
                    CASE WHEN cl.loss = ' '
                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                              + '-'
                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                              + '-' + 'X' + '-' + 'X'
                         WHEN cl.loss2 = ' '
                         THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                              + '-'
                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                              + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                              + '-' + 'X'
                         ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                              + '-'
                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                              + '-' + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                              + '-'
                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss2)))
                    END AS CLM_CD ,
                    CASE WHEN SUBR.SBRGTN_CD IS NOT NULL THEN 'SUY'
                         WHEN SUBU.SBRGTN_CD IS NOT NULL THEN 'SUU'
                         ELSE 'SUN'
                    END AS SUBR_CD
          FROM      AW_SRC.premium_singapore.clm100 c
					JOIN #pa_claims pa ON pa.claim = c.claim
                    JOIN AW_SRC.premium_singapore.Clm120 cl ON c.claim = cl.claim
                    LEFT JOIN ( SELECT DISTINCT
                                        CASE WHEN cl.loss = ' '
                                             THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                                  + '-'
                                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                                  + '-' + 'X' + '-' + 'X'
                                             WHEN cl.loss2 = ' '
                                             THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                                  + '-'
                                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                                  + '-'
                                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                                  + '-' + 'X'
                                             ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                                  + '-'
                                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                                  + '-'
                                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                                  + '-'
                                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss2)))
                                        END AS CLM_CD ,
                                        Sub_stat AS SBRGTN_CD
                                FROM    AW_SRC.premium_singapore.clm100 c
                                        LEFT JOIN AW_SRC.premium_singapore.Clm120 cl ON c.claim = cl.claim
                                        LEFT JOIN AW_SRC.premium_singapore.clm140 cs ON c.claim = cs.claim
                                WHERE   Sub_stat = 'R'
                              ) SUBR ON SUBR.CLM_CD = CASE WHEN cl.loss = ' '
                                                           THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                                              + '-' + 'X'
                                                              + '-' + 'X'
                                                           WHEN cl.loss2 = ' '
                                                           THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                                              + '-' + 'X'
                                                           ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss2)))
                                                      END
                    LEFT JOIN ( SELECT  CASE WHEN cl.loss = ' '
                                             THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                                  + '-'
                                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                                  + '-' + 'X' + '-' + 'X'
                                             WHEN cl.loss2 = ' '
                                             THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                                  + '-'
                                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                                  + '-'
                                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                                  + '-' + 'X'
                                             ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                                  + '-'
                                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                                  + '-'
                                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                                  + '-'
                                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss2)))
                                        END AS CLM_CD ,
                                        Sub_stat AS SBRGTN_CD
                                FROM    AW_SRC.premium_singapore.clm100 c
                                        LEFT JOIN AW_SRC.premium_singapore.Clm120 cl ON c.claim = cl.claim
                                        LEFT JOIN AW_SRC.premium_singapore.clm140 cs ON c.claim = cs.claim
                                WHERE   Sub_stat = 'U'
                              ) SUBU ON SUBU.CLM_CD = CASE WHEN cl.loss = ' '
                                                           THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                                              + '-' + 'X'
                                                              + '-' + 'X'
                                                           WHEN cl.loss2 = ' '
                                                           THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                                              + '-' + 'X'
                                                           ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss2)))
                                                      END
        ) b;

					--Get Assured names from Policy master table uwm100 --
					IF EXISTS ( SELECT    *
                              FROM      tempdb.dbo.sysobjects
                              WHERE     id = OBJECT_ID('TEMPDB.DBO.#CLAIM_ASSURED') )
                    DROP TABLE #CLAIM_ASSURED;

					SELECT	a.claim,
							('PSG'+ a.insref + '_' + a.name1) AS insref
					INTO #CLAIM_ASSURED 
					FROM 
					(SELECT	c.claim,
							p.policy,
							p.rencnt,
							CASE WHEN ISNULL(p.insref, '') = ''
                                         THEN 'PA_ALL_01'
										 ELSE RTRIM(LTRIM(p.insref)) END AS insref,
							RTRIM(LTRIM(p.name1)) AS name1, 
							RANK() OVER (PARTITION BY p.policy,p.rencnt ORDER BY p.endcnt DESC) AS is_current
					FROM	
							AW_SRC.premium_singapore.uwm100 p
							INNER JOIN AW_SRC.premium_singapore.clm100 c ON p.policy = c.policy AND p.rencnt = c.rencnt
							INNER JOIN #pa_claims ON #pa_claims.claim = c.claim
					WHERE	c.branch = 'SB'
							AND ISNULL(p.deleted_flag, 0) != 1
							
					) a
					WHERE a.is_current =1;



				INSERT  INTO EDW_Staging..[STG_CLM_CBE_Claim_premium]
                SELECT DISTINCT
                        CASE WHEN cl.loss = ' '
                             THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                  + '-' + 'X' + '-' + 'X'
                             WHEN cl.loss2 = ' '
                             THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                  + '-' + 'X'
                             ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                  + '-'
                                  + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss2)))
                        END AS CLM_CD ,
						case when ISNULL(c.loss1, '') + ISNULL(c.loss2, '') + ISNULL(c.loss3,'') = ' ' then '-9999'
						else ISNULL(c.loss1, '') + ISNULL(c.loss2, '') + ISNULL(c.loss3,'') 
                        END AS CLM_NAME ,
                        LTRIM(RTRIM(c.claim)) AS CLM_MST_REF ,
                        c.policy + '_' + CAST(c.rencnt AS VARCHAR(2)) + '_' + RTRIM(pa.class) + '_' + RTRIM(pa.prfcde) AS MSTR_PLCY_CD ,
                        '1' AS CLM_TYPE_CD ,
                        stmap.ClaimStatusCode AS CLM_STAT_CD ,
                        '-9999 ' AS LOSS_BRKR_REF1 ,
                        '-9999 ' AS LOSS_BRKR_REF2 ,
                        CASE WHEN ISNULL(c.losdat, '') = ' ' THEN '01/01/1900'
                             ELSE CASE WHEN ISDATE(CONVERT (VARCHAR(40), c.losdat, 101)) = 0
                                       THEN CONVERT (VARCHAR(40), c.entdat, 101)
                                       ELSE CONVERT (VARCHAR(40), c.losdat, 101)
                                  END
                        END AS DT_LOSS_FROM ,
                        CASE WHEN ISNULL(c.losdat, '') = ' ' THEN '01/01/1900'
                             ELSE CASE WHEN ISDATE(CONVERT (VARCHAR(40), c.losdat, 101)) = 0
                                       THEN CONVERT (VARCHAR(40), c.entdat, 101)
                                       ELSE CONVERT (VARCHAR(40), c.losdat, 101)
                                  END
                        END AS DT_LOSS_TO ,
                        CASE WHEN ISNULL(c.losdat, '') = ' ' THEN '01/01/1900'
                             ELSE CASE WHEN ISDATE(CONVERT (VARCHAR(40), c.losdat, 101)) = 0
                                       THEN CONVERT (VARCHAR(40), c.entdat, 101)
                                       ELSE CONVERT (VARCHAR(40), c.losdat, 101)
                                  END
                        END AS EVNT_DT ,
                        CONVERT (VARCHAR(40), c.notdat, 101) AS ADVSD_DT ,
                        CONVERT (VARCHAR(40), c.entdat, 101) AS ATTACH_DT ,
                        '01/01/1900' AS DT_LAST_MVMT ,
                        CASE WHEN ce.claim IS NULL THEN '01/01/1900'
                             ELSE CONVERT (VARCHAR(40), ce.stdat, 101)
                        END AS DT_LAST_SEEN ,
                        CASE WHEN c.nxtdat IS NULL THEN '01/01/1900'
                             ELSE CONVERT (VARCHAR(40), c.nxtdat, 101)
                        END AS NEXT_REV_DT ,
                        CASE WHEN ce.claim IS NULL THEN '01/01/1900'
                             ELSE CONVERT (VARCHAR(40), ce.stdat, 101)
                        END AS DT_LAST_UPDT ,
                        CASE WHEN ce.clstat = 'C'
                             THEN CONVERT(VARCHAR(40), ce.stdat, 101)
                             ELSE '01/01/1900'
                        END AS CLM_CLSD_DT ,
                        '-9999' AS DT_LOSS_QUAL_CD ,
						'-9999' AS LVL1_CAT_CD ,
                        CASE WHEN cat1.sval IS NOT NULL
                            THEN 'PSG'+cat1.sval
                            ELSE '-9999'
                        END AS LVL2_CAT_CD ,
                        '-9999 ' AS LVL3_CAT_CD ,
                        'SINGAST' AS HNDL_BRANCH_CD ,
                        '-9999' AS ORGN_BRANCH_CD ,
                        CASE WHEN cs.SUBR_CD IS NULL THEN '-9999'
                             ELSE cs.SUBR_CD
                        END AS SBRGTN_CD ,
                        '-9999' AS DNL_REASON_CD ,
                        --ISNULL('CS' + NULLIF(dbo.get_premium_stat_value(c.styp20,c.sval20,'082'),''), '-9999') AS ACTN_CD ,
						ISNULL('CS' + NULLIF(SUBSTRING(c.sval20,IIF(CHARINDEX('082',c.styp20, 1)=0,NULL,CHARINDEX('082',c.styp20, 1)), 4),'') , '-9999') AS ACTN_CD ,
                        ISNULL(h.login_id, '-9999') AS CLM_HNDLR_CD ,
                        ISNULL(u.login_id, '-9999') AS EMP_CLM_HNDLR_CD ,
                        '-9999' AS INTGRTD_OCC_CD ,
                        '-9999' AS NRTV_GRP_CD ,
                        'PSG' + CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                        + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant))) AS CLMT_CD ,
                        'PSG' + c.agent AS LOSS_BRKR_CD ,
                        ca.insref AS ASSRD_CD ,
                        ISNULL(u.login_id, '-9999') AS USR_LAST_UPDT_CD ,
                        corig.CountryCode AS LOSS_AREA_CD ,
                        ISNULL('PSG'+loc.loss, '-9999') AS LOSS_CAUSE_CD ,
                        CASE WHEN cl.loss2 = ' ' THEN '-9999'
                             ELSE cl.loss2
                        END AS LOSS_ANLYS2_CD ,
                        '-9999' AS LOSS_ANLYS3_CD ,
                        '-9999' AS LOSS_ANLYS4_CD ,
                        '-9999 ' AS ADVICE_TYPE_QUALIFIER ,
                        CASE WHEN c.nxtdat IS NULL THEN '01/01/1900'
                             ELSE CONVERT (VARCHAR(40), c.nxtdat, 101)
                        END AS DIARY_DUE_DT ,
                        '-9999' AS DIARY_FREQ ,
                        '-9999' AS DIARY_EMPLOYEE_NM ,
                        @source_key AS source_key
                FROM    AW_SRC.premium_singapore.clm100 c
                        INNER JOIN #pa_claims pa ON pa.claim = c.claim
						INNER JOIN AW_SRC.premium_singapore.Clm120 cl ON c.claim = cl.claim
						LEFT JOIN #clmentry ce ON c.claim = ce.claim 
						LEFT JOIN #CLAIM_ASSURED ca ON ca.claim = c.claim
                        LEFT JOIN #CLMSUBR cs ON cs.CLM_CD = CASE
                                                              WHEN cl.loss = ' '
                                                              THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                                              + '-' + 'X'
                                                              + '-' + 'X'
                                                              WHEN cl.loss2 = ' '
                                                              THEN CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                                              + '-' + 'X'
                                                              ELSE CONVERT(VARCHAR(50), LTRIM(RTRIM(c.claim)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.clmant)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss)))
                                                              + '-'
                                                              + CONVERT(VARCHAR(10), LTRIM(RTRIM(cl.loss2)))
                                                              END
                        LEFT JOIN #CATCLAIM stg ON c.claim = stg.claim
						LEFT JOIN aw_src.premium_singapore.xmm048 cat1 ON stg.sval = cat1.sval
                        LEFT JOIN DM_DataStandard.[premium].[ClaimStatusMap] stmap ON ce.clstat = stmap.PremiumClaimStatusCode
                        LEFT JOIN DM_DataStandard.[premium].[CountryMap] corig ON c.cntry = corig.PremiumCountryCode
						LEFT JOIN AW_SRC.premium_singapore.xmm007 loc ON cl.loss = loc.loss
                        LEFT JOIN DM_DataStandard.premium.LoginUserMap u ON ce.entid = u.premium_user_id
						LEFT JOIN DM_DataStandard.premium.LoginUserMap h ON c.nxtid = h.premium_user_id
                WHERE   1 = 1
                        AND c.branch = 'SB' ;	

        SET @vn_rows_processed = ROWCOUNT_BIG();
        		
		/*Update for claim 'AF0000013'*/

        UPDATE  EDW_Staging..[STG_CLM_CBE_Claim_premium]
        SET     CLMT_CD = 'PSGAF00000131'
        WHERE   CLMT_CD = 'PSGAF00000132';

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
