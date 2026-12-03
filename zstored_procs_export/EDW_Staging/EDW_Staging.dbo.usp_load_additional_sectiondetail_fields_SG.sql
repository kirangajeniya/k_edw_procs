-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_additional_sectiondetail_fields_SG


CREATE PROCEDURE dbo.usp_load_additional_sectiondetail_fields_SG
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
        
        DELETE  EDW_Staging.dbo.ADDITIONAL_SECTIONDETAIL_FIELDS
        WHERE   source_key = @source_key; 

/*--Delta load - Number of days to stage--*/
			DECLARE @days_tostage INT;
			SELECT  @days_tostage = control_value_int
			FROM    EDW_PREPROD.edw2.build_control
			WHERE   control_name = 'premium_days_to_stage';

				/* Create dataset to list the facultative and treaty policies from uwm200 
				FNP = Facultative Non Propotional
				TTY = Treaty
				*/
       IF EXISTS ( SELECT  *
                            FROM    tempdb.dbo.sysobjects
                            WHERE   id = OBJECT_ID('tempdb.dbo.#ri_policies') )
                    DROP  TABLE #ri_policies;
			
                SELECT  DISTINCT
                        a.policy ,
                        a.rencnt ,
                        a.PolicyCodeType ,
                        rico = CASE WHEN PolicyCodeType = 'FNP' THEN NULL
                                    ELSE a.rico
                               END
                INTO    #ri_policies
                FROM    ( SELECT    ri.policy ,
                                    ri.rencnt ,
								  --ri.endcnt ,
								  --rp.rico ,
                                    CASE WHEN rp.csftq IN ( 'C', 'D', 'F', '' )
                                         THEN 'FNP'
                                         ELSE 'TTY'
                                    END AS PolicyCodeType ,
                                    rp.rico
                          FROM      AW_SRC.premium_singapore.uwm200 ri
                                    INNER JOIN AW_SRC.premium_singapore.uwm100 p ON p.policy = ri.policy
                                                              AND p.rencnt = ri.rencnt
                                                              AND p.endcnt = ri.endcnt
                                    INNER JOIN AW_SRC.premium_singapore.uwd200 rp ON rp.policy = ri.policy
                                                              AND rp.rencnt = ri.rencnt
                                                              AND rp.endcnt = ri.endcnt
                          WHERE     p.branch = 'SB'
                                    AND ( rp.ripr != 0
                                          OR ( rp.ric1 + rp.ric2 ) != 0
                                        )
                                    AND ISNULL(ri.deleted_flag, 0) != 1
                                    AND ISNULL(p.deleted_flag, 0) != 1
                                    AND ISNULL(rp.deleted_flag, 0) != 1
                        ) AS a
                WHERE   rico IS NOT NULL;

			/*Create dataset to list policies for still open/reopen claims which were raised prior to acquisition*/

			IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('TEMPDB.DBO.#CLMENTRY'))
            DROP TABLE #CLMENTRY;

            SELECT  DISTINCT
					c.claim ,
					c.policy ,
					c.rencnt
			INTO	#CLMENTRY
            FROM    AW_SRC.premium_singapore.clm100 c
			WHERE	
					(EXISTS	(SELECT 1 FROM AW_SRC.premium_singapore.clm130 gp WHERE c.claim = gp.claim AND CAST(ISNULL(gp.trndat,gp.entdat) AS DATE) >= '2015-04-01')
					OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm131 gr WHERE c.claim = gr.claim AND CAST(ISNULL(gr.trndat,gr.entdat) AS DATE) >= '2015-04-01')
					OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm301 cp WHERE c.claim = cp.claim AND CAST(ISNULL(cp.trndat,cp.entdat) AS DATE) >= '2015-04-01')
					OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm300 cr WHERE c.claim = cr.claim AND CAST(cr.entdat AS DATE) >= '2015-04-01')
					OR CAST(c.entdat AS DATE) >= '2015-04-01')

			/*Create dataset for post acquisition policies*/
			
			IF EXISTS ( SELECT  *
							FROM    tempdb.dbo.sysobjects
							WHERE   id = OBJECT_ID('TEMPDB.DBO.#postacquisition_policy') )
			DROP TABLE #postacquisition_policy;

			SELECT  DISTINCT
					policy AS policy,
					rencnt AS rencnt
			INTO	#postacquisition_policy
			FROM    AW_SRC.premium_singapore.uwm100 p
			WHERE   ( ISNULL(p.comdat, p.trndat) >= '2015-04-01'
					  OR p.trndat >= '2015-04-01'
					  OR p.expdat >= '2015-04-01'
					  OR EXISTS ( SELECT    1
								  FROM      #CLMENTRY c
								  WHERE     c.policy = p.policy
											AND c.rencnt = p.rencnt )
					
					)
					AND (CASE WHEN endcnt =0 and releas =0 THEN 0 ELSE 1 END) = 1 --include only released policies;

			CREATE INDEX temp ON #postacquisition_policy(policy,rencnt) ;
		
        INSERT  INTO EDW_Staging.dbo.ADDITIONAL_SECTIONDETAIL_FIELDS
                ( POLICYCODE ,
                  SECTIONCODE ,
                  SECTIONDETAILCODE ,
                  ProfitCentreCD ,
                  BOUNCEBACKCODE ,
                  CAMPAIGNCODE ,
                  CONSTRUCTION ,
                  DROPNO ,
                  ESTMAXLOSS ,
                  HAZARDLEVEL ,
                  NOOFPERSONINSURED ,
                  MAKEMODEL ,
                  NEXTSURVEY ,
                  OCCUPATION ,
                  PREMIUMPAYMENTTYPE ,
                  PROFESSION ,
                  RISKCLASSIFICATION ,
                  SUPPCUSTINDPN ,
                  SURVEYDONE ,
                  CAUSEOFLOSS ,
                  INSURANCESCHEME ,
                  TRAVELREGION ,
                  TYPEOFCOVER ,
                  [PLAN] ,
                  YEWLIANSPARKSCHM ,
                  CRESTAZONE ,
                  BUSINESSTYPE ,
                  CLASSIFICATION ,
                  INCLUDINGUSACAN ,
                  CORPORATEGROUP ,
                  TRADEOCCUPCODE ,
                  TRADECODE ,
                  HAZARDLEVELL ,
                  OCCUPIEDBYHOWNER ,
                  PROFITCENTERPKG ,
                  source_key
                )
                SELECT  DISTINCT
                        REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                        ProfitCentreCD ,
                        BOUNCEBACKCODE ,
                        CAMPAIGNCODE ,
                        CONSTRUCTION ,
                        DROPNO ,
                        ESTMAXLOSS ,
                        HAZARDLEVEL ,
                        NOOFPERSONINSURED ,
                        MAKEMODEL ,
                        NEXTSURVEY ,
                        OCCUPATION ,
                        PREMIUMPAYMENTTYPE ,
                        PROFESSION ,
                        RISKCLASSIFICATION ,
                        SUPPCUSTINDPN ,
                        SURVEYDONE ,
                        CAUSEOFLOSS ,
                        INSURANCESCHEME ,
                        TRAVELREGION ,
                        TYPEOFCOVER ,
                        [PLAN] ,
                        YEWLIANSPARKSCHM ,
                        CRESTAZONE ,
                        BUSINESSTYPE ,
                        CLASSIFICATION ,
                        INCLUDINGUSACAN ,
                        CORPORATEGROUP ,
                        TRADEOCCUPCODE ,
                        TRADECODE ,
                        HAZARDLEVELL ,
                        OCCUPIEDBYHOWNER ,
                        PROFITCENTERPKG ,
                        @source_key
                FROM    ( SELECT    p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(bus_c.class AS VARCHAR(5)), 0) AS SectionCode ,
                                    p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(bus_c.class AS VARCHAR(5)), 0) + '_' + ISNULL(CAST(bus_c.prfcde AS VARCHAR(5)), 0) AS SectionDetailCode ,
                                    bus_c.prfcde AS ProfitCentreCD ,
                                    CASE WHEN VW.StatTypeCode = 001
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 001
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 001
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 001
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 001
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 001
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 001
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 001
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 001
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 001
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 001
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 001
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 001
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 001
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 001
                                         THEN VW14.StatValueShortDesc
                                    END AS BOUNCEBACKCODE ,
                                    CASE WHEN VW.StatTypeCode = 002
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 002
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 002
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 002
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 002
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 002
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 002
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 002
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 002
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 002
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 002
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 002
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 002
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 002
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 002
                                         THEN VW14.StatValueShortDesc
                                    END AS CAMPAIGNCODE ,
                                    CASE WHEN VW.StatTypeCode = 003
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 003
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 003
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 003
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 003
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 003
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 003
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 003
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 003
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 003
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 003
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 003
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 003
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 003
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 003
                                         THEN VW14.StatValueShortDesc
                                    END AS CONSTRUCTION ,
                                    CASE WHEN VW.StatTypeCode = 004
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 004
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 004
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 004
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 004
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 004
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 004
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 004
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 004
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 004
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 004
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 004
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 004
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 004
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 004
                                         THEN VW14.StatValueShortDesc
                                    END AS DROPNO ,
                                    CASE WHEN VW.StatTypeCode = 005
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 005
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 005
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 005
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 005
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 005
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 005
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 005
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 005
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 005
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 005
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 005
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 005
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 005
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 005
                                         THEN VW14.StatValueShortDesc
                                    END AS ESTMAXLOSS ,
                                    CASE WHEN VW.StatTypeCode = 007
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 007
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 007
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 007
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 007
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 007
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 007
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 007
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 007
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 007
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 007
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 007
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 007
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 007
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 007
                                         THEN VW14.StatValueShortDesc
                                    END AS HAZARDLEVEL ,
                                    CASE WHEN VW.StatTypeCode = 008
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 008
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 008
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 008
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 008
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 008
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 008
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 008
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 008
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 008
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 008
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 008
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 008
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 008
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 008
                                         THEN VW14.StatValueShortDesc
                                    END AS NOOFPERSONINSURED ,
                                    CASE WHEN VW.StatTypeCode = 009
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 009
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 009
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 009
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 009
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 009
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 009
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 009
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 009
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 009
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 009
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 009
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 009
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 009
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 009
                                         THEN VW14.StatValueShortDesc
                                    END AS MAKEMODEL ,
                                    CASE WHEN VW.StatTypeCode = 010
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 010
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 010
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 010
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 010
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 010
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 010
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 010
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 010
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 010
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 010
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 010
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 010
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 010
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 010
                                         THEN VW14.StatValueShortDesc
                                    END AS NEXTSURVEY ,
                                    CASE WHEN VW.StatTypeCode = 011
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 011
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 011
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 011
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 011
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 011
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 011
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 011
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 011
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 011
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 011
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 011
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 011
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 011
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 011
                                         THEN VW14.StatValueShortDesc
                                    END AS OCCUPATION ,
                                    CASE WHEN VW.StatTypeCode = 012
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 012
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 012
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 012
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 012
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 012
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 012
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 012
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 012
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 012
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 012
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 012
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 012
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 012
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 012
                                         THEN VW14.StatValueShortDesc
                                    END AS PREMIUMPAYMENTTYPE ,
                                    CASE WHEN VW.StatTypeCode = 013
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 013
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 013
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 013
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 013
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 013
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 013
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 013
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 013
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 013
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 013
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 013
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 013
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 013
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 013
                                         THEN VW14.StatValueShortDesc
                                    END AS PROFESSION ,
                                    CASE WHEN VW.StatTypeCode = 014
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 014
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 014
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 014
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 014
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 014
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 014
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 014
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 014
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 014
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 014
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 014
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 014
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 014
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 014
                                         THEN VW14.StatValueShortDesc
                                    END AS RISKCLASSIFICATION ,
                                    CASE WHEN VW.StatTypeCode = 015
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 015
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 015
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 015
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 015
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 015
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 015
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 015
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 015
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 015
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 015
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 015
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 015
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 015
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 015
                                         THEN VW14.StatValueShortDesc
                                    END AS SUPPCUSTINDPN ,
                                    CASE WHEN VW.StatTypeCode = 016
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 016
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 016
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 016
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 016
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 016
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 016
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 016
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 016
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 016
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 016
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 016
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 016
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 016
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 016
                                         THEN VW14.StatValueShortDesc
                                    END AS SURVEYDONE ,
                                    CASE WHEN VW.StatTypeCode = 019
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 019
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 019
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 019
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 019
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 019
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 019
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 019
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 019
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 019
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 019
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 019
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 019
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 019
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 019
                                         THEN VW14.StatValueShortDesc
                                    END AS CAUSEOFLOSS ,
                                    CASE WHEN VW.StatTypeCode = 025
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 025
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 025
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 025
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 025
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 025
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 025
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 025
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 025
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 025
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 025
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 025
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 025
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 025
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 025
                                         THEN VW14.StatValueShortDesc
                                    END AS INSURANCESCHEME ,
                                    CASE WHEN VW.StatTypeCode = 026
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 026
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 026
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 026
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 026
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 026
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 026
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 026
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 026
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 026
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 026
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 026
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 026
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 026
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 026
                                         THEN VW14.StatValueShortDesc
                                    END AS TRAVELREGION ,
                                    CASE WHEN VW.StatTypeCode = 027
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 027
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 027
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 027
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 027
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 027
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 027
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 027
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 027
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 027
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 027
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 027
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 027
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 027
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 027
                                         THEN VW14.StatValueShortDesc
                                    END AS TYPEOFCOVER ,
                                    CASE WHEN VW.StatTypeCode = 028
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 028
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 028
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 028
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 028
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 028
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 028
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 028
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 028
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 028
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 028
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 028
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 028
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 028
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 028
                                         THEN VW14.StatValueShortDesc
                                    END AS [PLAN] ,
                                    CASE WHEN VW.StatTypeCode = 029
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 029
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 029
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 029
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 029
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 029
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 029
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 029
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 029
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 029
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 029
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 029
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 029
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 029
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 029
                                         THEN VW14.StatValueShortDesc
                                    END AS YEWLIANSPARKSCHM ,
                                    CASE WHEN VW.StatTypeCode = 030
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 030
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 030
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 030
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 030
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 030
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 030
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 030
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 030
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 030
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 030
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 030
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 030
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 030
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 030
                                         THEN VW14.StatValueShortDesc
                                    END AS CRESTAZONE ,
                                    CASE WHEN VW.StatTypeCode = 031
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 031
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 031
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 031
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 031
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 031
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 031
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 031
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 031
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 031
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 031
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 031
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 031
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 031
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 031
                                         THEN VW14.StatValueShortDesc
                                    END AS BUSINESSTYPE ,
                                    CASE WHEN VW.StatTypeCode = 038
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 038
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 038
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 038
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 038
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 038
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 038
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 038
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 038
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 038
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 038
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 038
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 038
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 038
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 038
                                         THEN VW14.StatValueShortDesc
                                    END AS CLASSIFICATION ,
                                    CASE WHEN VW.StatTypeCode = 040
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 040
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 040
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 040
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 040
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 040
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 040
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 040
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 040
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 040
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 040
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 040
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 040
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 040
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 040
                                         THEN VW14.StatValueShortDesc
                                    END AS INCLUDINGUSACAN ,
                                    CASE WHEN VW.StatTypeCode = 041
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 041
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 041
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 041
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 041
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 041
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 041
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 041
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 041
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 041
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 041
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 041
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 041
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 041
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 041
                                         THEN VW14.StatValueShortDesc
                                    END AS CORPORATEGROUP ,
                                    CASE WHEN VW.StatTypeCode = 051
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 051
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 051
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 051
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 051
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 051
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 051
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 051
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 051
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 051
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 051
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 051
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 051
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 051
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 051
                                         THEN VW14.StatValueShortDesc
                                    END AS TRADEOCCUPCODE ,
                                    CASE WHEN VW.StatTypeCode = 052
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 052
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 052
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 052
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 052
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 052
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 052
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 052
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 052
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 052
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 052
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 052
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 052
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 052
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 052
                                         THEN VW14.StatValueShortDesc
                                    END AS TRADECODE ,
                                    CASE WHEN VW.StatTypeCode = 053
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 053
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 053
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 053
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 053
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 053
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 053
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 053
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 053
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 053
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 053
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 053
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 053
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 053
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 053
                                         THEN VW14.StatValueShortDesc
                                    END AS HAZARDLEVELL ,
                                    CASE WHEN VW.StatTypeCode = 073
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 073
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 073
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 073
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 073
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 073
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 073
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 073
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 073
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 073
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 073
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 073
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 073
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 073
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 073
                                         THEN VW14.StatValueShortDesc
                                    END AS OCCUPIEDBYHOWNER ,
                                    CASE WHEN VW.StatTypeCode = 079
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 079
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 079
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 079
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 079
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 079
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 079
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 079
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 079
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 079
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 079
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 079
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 079
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 079
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 079
                                         THEN VW14.StatValueShortDesc
                                    END AS PROFITCENTERPKG ,
                                    RANK() OVER ( PARTITION BY p.policy,p.rencnt, bus_c.class, bus_c.prfcde ORDER BY p.endcnt DESC,riskgp,riskno) AS RnkofCoveragetype_NULL
                          FROM      AW_SRC.premium_singapore.uwm100 p
									INNER JOIN #postacquisition_policy pa ON	pa.policy = p.policy 
																				AND pa.rencnt = p.rencnt
                                    LEFT JOIN AW_SRC.premium_singapore.uwm120 bus_c ON bus_c.policy = p.policy
                                                              AND bus_c.rencnt = p.rencnt
                                                              AND bus_c.endcnt = p.endcnt
                                    LEFT JOIN AW_SRC.premium_singapore.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW ON SUBSTRING(bus_c.styp20,
                                                              1, 3) = VW.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              1, 4) = VW.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW1 ON SUBSTRING(bus_c.styp20,
                                                              5, 3) = VW1.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              5, 4) = VW1.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW2 ON SUBSTRING(bus_c.styp20,
                                                              9, 3) = VW2.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              9, 4) = VW2.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW3 ON SUBSTRING(bus_c.styp20,
                                                              13, 3) = VW3.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              13, 4) = VW3.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW4 ON SUBSTRING(bus_c.styp20,
                                                              17, 3) = VW4.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              17, 4) = VW4.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW5 ON SUBSTRING(bus_c.styp20,
                                                              21, 3) = VW5.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              21, 4) = VW5.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW6 ON SUBSTRING(bus_c.styp20,
                                                              25, 3) = VW6.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              25, 4) = VW6.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW7 ON SUBSTRING(bus_c.styp20,
                                                              29, 3) = VW7.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              29, 4) = VW7.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW8 ON SUBSTRING(bus_c.styp20,
                                                              33, 3) = VW8.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              33, 4) = VW8.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW9 ON SUBSTRING(bus_c.styp20,
                                                              37, 3) = VW9.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              37, 4) = VW9.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW10 ON SUBSTRING(bus_c.styp20,
                                                              41, 3) = VW10.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              41, 4) = VW10.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW11 ON SUBSTRING(bus_c.styp20,
                                                              45, 3) = VW11.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              45, 4) = VW11.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW12 ON SUBSTRING(bus_c.styp20,
                                                              49, 3) = VW12.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              49, 4) = VW12.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW13 ON SUBSTRING(bus_c.styp20,
                                                              53, 3) = VW13.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              53, 4) = VW13.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW14 ON SUBSTRING(bus_c.styp20,
                                                              57, 3) = VW14.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              57, 4) = VW14.StatValueCode
                          WHERE     1 = 1
									AND ISNULL(p.deleted_flag, 0) != 1
									AND ISNULL(bus_c.deleted_flag, 0) != 1
									--AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                        ) AS a
                WHERE   a.RnkofCoveragetype_NULL = 1
                
				UNION ALL				
				/* RI sectiondetail Code for Facultative Policy */
                SELECT  DISTINCT
                        REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                        ProfitCentreCD ,
                        BOUNCEBACKCODE ,
                        CAMPAIGNCODE ,
                        CONSTRUCTION ,
                        DROPNO ,
                        ESTMAXLOSS ,
                        HAZARDLEVEL ,
                        NOOFPERSONINSURED ,
                        MAKEMODEL ,
                        NEXTSURVEY ,
                        OCCUPATION ,
                        PREMIUMPAYMENTTYPE ,
                        PROFESSION ,
                        RISKCLASSIFICATION ,
                        SUPPCUSTINDPN ,
                        SURVEYDONE ,
                        CAUSEOFLOSS ,
                        INSURANCESCHEME ,
                        TRAVELREGION ,
                        TYPEOFCOVER ,
                        [PLAN] ,
                        YEWLIANSPARKSCHM ,
                        CRESTAZONE ,
                        BUSINESSTYPE ,
                        CLASSIFICATION ,
                        INCLUDINGUSACAN ,
                        CORPORATEGROUP ,
                        TRADEOCCUPCODE ,
                        TRADECODE ,
                        HAZARDLEVELL ,
                        OCCUPIEDBYHOWNER ,
                        PROFITCENTERPKG ,
                        @source_key
                FROM    ( SELECT    'RI_' + p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    'RI_' + p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(bus_c.class AS VARCHAR(5)), 0) AS SectionCode ,
                                    'RI_' + p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + ISNULL(CAST(bus_c.class AS VARCHAR(5)), 0) + '_' + ISNULL(CAST(bus_c.riskgp AS VARCHAR(5)), 0) AS SectionDetailCode ,
                                    bus_c.prfcde AS ProfitCentreCD ,
                                    CASE WHEN VW.StatTypeCode = 001
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 001
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 001
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 001
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 001
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 001
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 001
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 001
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 001
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 001
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 001
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 001
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 001
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 001
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 001
                                         THEN VW14.StatValueShortDesc
                                    END AS BOUNCEBACKCODE ,
                                    CASE WHEN VW.StatTypeCode = 002
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 002
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 002
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 002
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 002
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 002
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 002
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 002
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 002
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 002
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 002
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 002
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 002
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 002
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 002
                                         THEN VW14.StatValueShortDesc
                                    END AS CAMPAIGNCODE ,
                                    CASE WHEN VW.StatTypeCode = 003
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 003
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 003
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 003
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 003
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 003
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 003
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 003
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 003
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 003
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 003
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 003
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 003
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 003
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 003
                                         THEN VW14.StatValueShortDesc
                                    END AS CONSTRUCTION ,
                                    CASE WHEN VW.StatTypeCode = 004
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 004
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 004
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 004
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 004
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 004
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 004
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 004
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 004
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 004
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 004
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 004
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 004
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 004
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 004
                                         THEN VW14.StatValueShortDesc
                                    END AS DROPNO ,
                                    CASE WHEN VW.StatTypeCode = 005
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 005
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 005
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 005
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 005
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 005
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 005
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 005
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 005
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 005
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 005
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 005
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 005
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 005
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 005
                                         THEN VW14.StatValueShortDesc
                                    END AS ESTMAXLOSS ,
                                    CASE WHEN VW.StatTypeCode = 007
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 007
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 007
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 007
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 007
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 007
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 007
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 007
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 007
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 007
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 007
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 007
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 007
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 007
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 007
                                         THEN VW14.StatValueShortDesc
                                    END AS HAZARDLEVEL ,
                                    CASE WHEN VW.StatTypeCode = 008
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 008
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 008
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 008
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 008
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 008
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 008
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 008
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 008
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 008
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 008
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 008
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 008
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 008
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 008
                                         THEN VW14.StatValueShortDesc
                                    END AS NOOFPERSONINSURED ,
                                    CASE WHEN VW.StatTypeCode = 009
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 009
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 009
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 009
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 009
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 009
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 009
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 009
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 009
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 009
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 009
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 009
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 009
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 009
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 009
                                         THEN VW14.StatValueShortDesc
                                    END AS MAKEMODEL ,
                                    CASE WHEN VW.StatTypeCode = 010
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 010
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 010
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 010
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 010
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 010
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 010
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 010
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 010
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 010
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 010
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 010
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 010
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 010
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 010
                                         THEN VW14.StatValueShortDesc
                                    END AS NEXTSURVEY ,
                                    CASE WHEN VW.StatTypeCode = 011
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 011
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 011
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 011
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 011
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 011
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 011
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 011
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 011
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 011
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 011
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 011
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 011
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 011
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 011
                                         THEN VW14.StatValueShortDesc
                                    END AS OCCUPATION ,
                                    CASE WHEN VW.StatTypeCode = 012
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 012
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 012
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 012
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 012
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 012
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 012
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 012
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 012
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 012
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 012
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 012
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 012
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 012
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 012
                                         THEN VW14.StatValueShortDesc
                                    END AS PREMIUMPAYMENTTYPE ,
                                    CASE WHEN VW.StatTypeCode = 013
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 013
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 013
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 013
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 013
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 013
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 013
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 013
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 013
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 013
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 013
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 013
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 013
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 013
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 013
                                         THEN VW14.StatValueShortDesc
                                    END AS PROFESSION ,
                                    CASE WHEN VW.StatTypeCode = 014
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 014
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 014
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 014
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 014
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 014
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 014
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 014
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 014
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 014
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 014
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 014
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 014
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 014
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 014
                                         THEN VW14.StatValueShortDesc
                                    END AS RISKCLASSIFICATION ,
                                    CASE WHEN VW.StatTypeCode = 015
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 015
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 015
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 015
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 015
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 015
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 015
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 015
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 015
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 015
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 015
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 015
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 015
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 015
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 015
                                         THEN VW14.StatValueShortDesc
                                    END AS SUPPCUSTINDPN ,
                                    CASE WHEN VW.StatTypeCode = 016
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 016
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 016
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 016
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 016
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 016
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 016
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 016
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 016
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 016
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 016
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 016
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 016
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 016
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 016
                                         THEN VW14.StatValueShortDesc
                                    END AS SURVEYDONE ,
                                    CASE WHEN VW.StatTypeCode = 019
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 019
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 019
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 019
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 019
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 019
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 019
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 019
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 019
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 019
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 019
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 019
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 019
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 019
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 019
                                         THEN VW14.StatValueShortDesc
                                    END AS CAUSEOFLOSS ,
                                    CASE WHEN VW.StatTypeCode = 025
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 025
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 025
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 025
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 025
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 025
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 025
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 025
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 025
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 025
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 025
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 025
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 025
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 025
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 025
                                         THEN VW14.StatValueShortDesc
                                    END AS INSURANCESCHEME ,
                                    CASE WHEN VW.StatTypeCode = 026
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 026
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 026
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 026
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 026
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 026
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 026
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 026
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 026
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 026
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 026
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 026
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 026
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 026
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 026
                                         THEN VW14.StatValueShortDesc
                                    END AS TRAVELREGION ,
                                    CASE WHEN VW.StatTypeCode = 027
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 027
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 027
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 027
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 027
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 027
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 027
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 027
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 027
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 027
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 027
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 027
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 027
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 027
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 027
                                         THEN VW14.StatValueShortDesc
                                    END AS TYPEOFCOVER ,
                                    CASE WHEN VW.StatTypeCode = 028
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 028
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 028
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 028
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 028
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 028
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 028
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 028
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 028
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 028
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 028
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 028
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 028
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 028
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 028
                                         THEN VW14.StatValueShortDesc
                                    END AS [PLAN] ,
                                    CASE WHEN VW.StatTypeCode = 029
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 029
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 029
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 029
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 029
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 029
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 029
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 029
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 029
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 029
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 029
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 029
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 029
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 029
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 029
                                         THEN VW14.StatValueShortDesc
                                    END AS YEWLIANSPARKSCHM ,
                                    CASE WHEN VW.StatTypeCode = 030
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 030
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 030
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 030
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 030
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 030
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 030
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 030
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 030
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 030
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 030
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 030
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 030
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 030
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 030
                                         THEN VW14.StatValueShortDesc
                                    END AS CRESTAZONE ,
                                    CASE WHEN VW.StatTypeCode = 031
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 031
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 031
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 031
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 031
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 031
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 031
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 031
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 031
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 031
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 031
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 031
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 031
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 031
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 031
                                         THEN VW14.StatValueShortDesc
                                    END AS BUSINESSTYPE ,
                                    CASE WHEN VW.StatTypeCode = 038
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 038
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 038
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 038
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 038
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 038
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 038
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 038
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 038
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 038
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 038
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 038
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 038
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 038
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 038
                                         THEN VW14.StatValueShortDesc
                                    END AS CLASSIFICATION ,
                                    CASE WHEN VW.StatTypeCode = 040
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 040
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 040
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 040
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 040
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 040
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 040
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 040
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 040
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 040
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 040
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 040
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 040
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 040
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 040
                                         THEN VW14.StatValueShortDesc
                                    END AS INCLUDINGUSACAN ,
                                    CASE WHEN VW.StatTypeCode = 041
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 041
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 041
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 041
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 041
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 041
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 041
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 041
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 041
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 041
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 041
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 041
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 041
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 041
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 041
                                         THEN VW14.StatValueShortDesc
                                    END AS CORPORATEGROUP ,
                                    CASE WHEN VW.StatTypeCode = 051
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 051
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 051
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 051
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 051
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 051
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 051
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 051
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 051
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 051
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 051
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 051
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 051
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 051
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 051
                                         THEN VW14.StatValueShortDesc
                                    END AS TRADEOCCUPCODE ,
                                    CASE WHEN VW.StatTypeCode = 052
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 052
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 052
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 052
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 052
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 052
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 052
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 052
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 052
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 052
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 052
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 052
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 052
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 052
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 052
                                         THEN VW14.StatValueShortDesc
                                    END AS TRADECODE ,
                                    CASE WHEN VW.StatTypeCode = 053
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 053
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 053
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 053
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 053
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 053
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 053
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 053
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 053
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 053
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 053
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 053
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 053
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 053
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 053
                                         THEN VW14.StatValueShortDesc
                                    END AS HAZARDLEVELL ,
                                    CASE WHEN VW.StatTypeCode = 073
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 073
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 073
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 073
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 073
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 073
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 073
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 073
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 073
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 073
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 073
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 073
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 073
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 073
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 073
                                         THEN VW14.StatValueShortDesc
                                    END AS OCCUPIEDBYHOWNER ,
                                    CASE WHEN VW.StatTypeCode = 079
                                         THEN VW.StatValueShortDesc
                                         WHEN VW1.StatTypeCode = 079
                                         THEN VW1.StatValueShortDesc
                                         WHEN VW2.StatTypeCode = 079
                                         THEN VW2.StatValueShortDesc
                                         WHEN VW3.StatTypeCode = 079
                                         THEN VW3.StatValueShortDesc
                                         WHEN VW4.StatTypeCode = 079
                                         THEN VW4.StatValueShortDesc
                                         WHEN VW5.StatTypeCode = 079
                                         THEN VW5.StatValueShortDesc
                                         WHEN VW6.StatTypeCode = 079
                                         THEN VW6.StatValueShortDesc
                                         WHEN VW7.StatTypeCode = 079
                                         THEN VW7.StatValueShortDesc
                                         WHEN VW8.StatTypeCode = 079
                                         THEN VW8.StatValueShortDesc
                                         WHEN VW9.StatTypeCode = 079
                                         THEN VW9.StatValueShortDesc
                                         WHEN VW10.StatTypeCode = 079
                                         THEN VW10.StatValueShortDesc
                                         WHEN VW11.StatTypeCode = 079
                                         THEN VW11.StatValueShortDesc
                                         WHEN VW12.StatTypeCode = 079
                                         THEN VW12.StatValueShortDesc
                                         WHEN VW13.StatTypeCode = 079
                                         THEN VW13.StatValueShortDesc
                                         WHEN VW14.StatTypeCode = 079
                                         THEN VW14.StatValueShortDesc
                                    END AS PROFITCENTERPKG ,
                                    RANK() OVER ( PARTITION BY p.policy,p.rencnt,bus_c.class, bus_c.prfcde ORDER BY bus_c.endcnt DESC,bus_c.riskgp,bus_c.riskno ) AS RnkofCoveragetype_NULL
                          FROM      #ri_policies ri
                                    INNER JOIN AW_SRC.premium_singapore.uwm100 p ON p.policy = ri.policy
																					AND p.rencnt = ri.rencnt
                                    INNER JOIN #postacquisition_policy pa ON pa.policy = p.policy
																			 AND pa.rencnt = p.rencnt
                                    LEFT JOIN AW_SRC.premium_singapore.uwm120 bus_c ON bus_c.policy = p.policy
                                                              AND bus_c.rencnt = p.rencnt
                                                              AND bus_c.endcnt = p.endcnt
                                    --LEFT JOIN AW_SRC.premium_singapore.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN AW_SRC.premium_singapore.xmm031 pc ON pc.poltyp = p.poltyp
									LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW ON SUBSTRING(bus_c.styp20,
                                                              1, 3) = VW.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              1, 4) = VW.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW1 ON SUBSTRING(bus_c.styp20,
                                                              5, 3) = VW1.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              5, 4) = VW1.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW2 ON SUBSTRING(bus_c.styp20,
                                                              9, 3) = VW2.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              9, 4) = VW2.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW3 ON SUBSTRING(bus_c.styp20,
                                                              13, 3) = VW3.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              13, 4) = VW3.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW4 ON SUBSTRING(bus_c.styp20,
                                                              17, 3) = VW4.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              17, 4) = VW4.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW5 ON SUBSTRING(bus_c.styp20,
                                                              21, 3) = VW5.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              21, 4) = VW5.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW6 ON SUBSTRING(bus_c.styp20,
                                                              25, 3) = VW6.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              25, 4) = VW6.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW7 ON SUBSTRING(bus_c.styp20,
                                                              29, 3) = VW7.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              29, 4) = VW7.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW8 ON SUBSTRING(bus_c.styp20,
                                                              33, 3) = VW8.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              33, 4) = VW8.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW9 ON SUBSTRING(bus_c.styp20,
                                                              37, 3) = VW9.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              37, 4) = VW9.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW10 ON SUBSTRING(bus_c.styp20,
                                                              41, 3) = VW10.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              41, 4) = VW10.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW11 ON SUBSTRING(bus_c.styp20,
                                                              45, 3) = VW11.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              45, 4) = VW11.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW12 ON SUBSTRING(bus_c.styp20,
                                                              49, 3) = VW12.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              49, 4) = VW12.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW13 ON SUBSTRING(bus_c.styp20,
                                                              53, 3) = VW13.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              53, 4) = VW13.StatValueCode
                                    LEFT JOIN AW_SRC.premium_singapore.VW_Statistics VW14 ON SUBSTRING(bus_c.styp20,
                                                              57, 3) = VW14.StatTypeCode
                                                              AND SUBSTRING(bus_c.sval20,
                                                              57, 4) = VW14.StatValueCode
                          WHERE     1 = 1
									AND ri.PolicyCodeType = 'FNP'
									AND ISNULL(p.deleted_flag, 0) != 1
									AND ISNULL(bus_c.deleted_flag, 0) != 1
									AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                        ) AS a
                WHERE   a.RnkofCoveragetype_NULL = 1
                
				UNION ALL

				/* RI Sectiondetail Code for Treaty Policy */
				SELECT  DISTINCT
                        REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        REPLACE(SectionDetailCode, ' ', '') AS SectionDetailCode ,
                        ProfitCentreCD ,
                        BOUNCEBACKCODE ,
                        CAMPAIGNCODE ,
                        CONSTRUCTION ,
                        DROPNO ,
                        ESTMAXLOSS ,
                        HAZARDLEVEL ,
                        NOOFPERSONINSURED ,
                        MAKEMODEL ,
                        NEXTSURVEY ,
                        OCCUPATION ,
                        PREMIUMPAYMENTTYPE ,
                        PROFESSION ,
                        RISKCLASSIFICATION ,
                        SUPPCUSTINDPN ,
                        SURVEYDONE ,
                        CAUSEOFLOSS ,
                        INSURANCESCHEME ,
                        TRAVELREGION ,
                        TYPEOFCOVER ,
                        [PLAN] ,
                        YEWLIANSPARKSCHM ,
                        CRESTAZONE ,
                        BUSINESSTYPE ,
                        CLASSIFICATION ,
                        INCLUDINGUSACAN ,
                        CORPORATEGROUP ,
                        TRADEOCCUPCODE ,
                        TRADECODE ,
                        HAZARDLEVELL ,
                        OCCUPIEDBYHOWNER ,
                        PROFITCENTERPKG ,
                        @source_key
                FROM    ( SELECT    'PSG' + UPPER(CAST(ri.rico AS VARCHAR(20))) AS PolicyCode ,
                                    'PSG' + UPPER(CAST(ri.rico AS VARCHAR(20))) + '01' AS SectionCode ,
									'PSG' + UPPER(CAST(ri.rico AS VARCHAR(20))) + '01001' AS SectionDetailCode ,
									'PSG' + UPPER(CAST(ri.rico AS VARCHAR(20))) + '01001001' AS CoverageCode ,
                                    NULL AS ProfitCentreCD ,
                                    NULL AS BOUNCEBACKCODE ,
                                    NULL AS CAMPAIGNCODE ,
                                    NULL AS CONSTRUCTION ,
                                    NULL AS DROPNO ,
                                    NULL AS ESTMAXLOSS ,
                                    NULL AS HAZARDLEVEL ,
                                    NULL AS NOOFPERSONINSURED ,
                                    NULL AS MAKEMODEL ,
                                    NULL AS NEXTSURVEY ,
                                    NULL AS OCCUPATION ,
                                    NULL AS PREMIUMPAYMENTTYPE ,
                                    NULL AS PROFESSION ,
                                    NULL AS RISKCLASSIFICATION ,
                                    NULL AS SUPPCUSTINDPN ,
                                    NULL AS SURVEYDONE ,
                                    NULL AS CAUSEOFLOSS ,
                                    NULL AS INSURANCESCHEME ,
                                    NULL AS TRAVELREGION ,
                                    NULL AS TYPEOFCOVER ,
                                    NULL AS [PLAN] ,
                                    NULL AS YEWLIANSPARKSCHM ,
                                    NULL AS CRESTAZONE ,
                                    NULL AS BUSINESSTYPE ,
                                    NULL AS CLASSIFICATION ,
                                    NULL AS INCLUDINGUSACAN ,
                                    NULL AS CORPORATEGROUP ,
                                    NULL AS TRADEOCCUPCODE ,
                                    NULL AS TRADECODE ,
                                    NULL AS HAZARDLEVELL ,
                                    NULL AS OCCUPIEDBYHOWNER ,
                                    NULL AS PROFITCENTERPKG ,
                                    RANK() OVER ( PARTITION BY pa.policy, pa.rencnt ORDER BY pa.policy ) AS RnkofCoveragetype_NULL
							FROM	#ri_policies ri
									INNER JOIN #postacquisition_policy pa on pa.policy = ri.policy and pa.rencnt = ri.rencnt
									INNER JOIN AW_SRC.premium_singapore.xmm025 tty ON ri.rico = tty.treaty
                            WHERE   1 = 1
                                    AND ri.PolicyCodeType = 'TTY'
                        ) AS a
                WHERE   a.RnkofCoveragetype_NULL = 1;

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
