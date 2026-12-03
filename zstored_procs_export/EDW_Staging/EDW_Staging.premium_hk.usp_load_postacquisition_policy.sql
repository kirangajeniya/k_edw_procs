-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_postacquisition_policy


CREATE PROCEDURE premium_hk.usp_load_postacquisition_policy
AS
BEGIN
	
	SET NOCOUNT ON;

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
		
	DECLARE @source_key TINYINT;
    SELECT @source_key = source_key
      FROM Insight.dbo.sources
     WHERE source_name = 'PREMIUM HONG KONG';


		/*--Delta load - Number of days to stage--*/
        DECLARE @days_tostage INT;
        SELECT  @days_tostage = control_value_int
        FROM    EDW_PREPROD.edw2.build_control
        WHERE   control_name = 'premium_hk_days_to_stage';
				
			IF OBJECT_ID('tempdb.dbo.#Postaq_claims') IS NOT NULL  
            DROP TABLE #Postaq_claims;  
        	
			--policy data in the recent few days--
            SELECT  DISTINCT  
                    p.policy ,  
                    p.rencnt  
            INTO    #Postaq_claims  
			FROM AW_SRC.premium_hongkong.uwm100_delta AS p
			WHERE  (CASE WHEN endcnt =0 and releas =0 THEN 0 ELSE 1 END) = 1 --include only released policies;	
		    AND ( ISNULL(p.comdat, p.trndat) >= '2015-04-01'
                  OR p.trndat >= '2015-04-01'
                  OR p.expdat >= '2015-04-01'
		    )
			AND (p.trndat > DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat > DATEADD(day,-@days_tostage, GETDATE())) 
			AND p.archived = 0
			AND p.tranty != 'Z'
            

			
			UNION ALL
			--claims policies, which belong to PA--
			--claims policies, that changed in the recent period
			SELECT	DISTINCT
					c.policy, c.rencnt
			FROM    AW_SRC.premium_hongkong.clm100_delta AS c  
			        --LEFT JOIN EDW_PREPROD.cognos.att_plcy p ON p.plcy_cd = c.policy+'_'+CAST(c.rencnt AS VARCHAR(3))
											--				   AND p.source_key = @source_key
			WHERE	
					(  EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm130_delta AS gp WHERE c.claim = gp.claim AND CAST(ISNULL(gp.trndat,gp.entdat) AS DATE) >= '2015-04-01' AND CAST(ISNULL(gp.trndat,gp.entdat) AS DATE) >= DATEADD(day,-@days_tostage, GETDATE())  AND gp.archived = 0)
					OR EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm131_delta AS gr WHERE c.claim = gr.claim AND CAST(ISNULL(gr.trndat,gr.entdat) AS DATE) >= '2015-04-01' AND CAST(ISNULL(gr.trndat,gr.entdat) AS DATE) > = DATEADD(day,-@days_tostage, GETDATE()) AND gr.archived = 0)
					OR EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm301_delta AS cp WHERE c.claim = cp.claim AND CAST(ISNULL(cp.trndat,cp.entdat) AS DATE) >= '2015-04-01' AND CAST(ISNULL(cp.trndat,cp.entdat) AS DATE) >= DATEADD(day,-@days_tostage, GETDATE())  AND cp.archived = 0)
					OR EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.clm300_delta AS cr WHERE c.claim= cr.claim AND CAST(cr.entdat AS DATE) >='2015-04-01' AND CAST(cr.entdat AS DATE) >=DATEADD(day,-@days_tostage, GETDATE()))
				    OR (c.entdat > DATEADD(day,-@days_tostage, GETDATE()) AND CAST(c.entdat AS DATE) >= '2015-04-01')
					OR (c.lastmodified_date > DATEADD(day,-@days_tostage, GETDATE()) )
					)
          	AND c.archived = 0
			AND EXISTS (SELECT 1 FROM AW_SRC.premium_hongkong.uwm100_delta AS sp WHERE sp.policy= c.policy AND sp.rencnt = c.rencnt AND sp.releas=1 AND sp.archived = 0)

 
			--AND p.be_id IS NULL
			;

		CREATE INDEX IX_hktempplcy ON #Postaq_claims(policy,rencnt);
				
	/*Create dataset for post acquisition policies*/
	TRUNCATE TABLE EDW_Staging.premium_hk.policy_postacquisition;

    BEGIN TRANSACTION;

	  ;WITH post_acquisition AS (
        SELECT  p.policy AS policy,
                p.rencnt AS rencnt,
				p.endcnt AS endcnt_latest,
				p.cedco AS cedco,
				p.agent,
				p.insref,
				MIN(p.comdat) OVER (PARTITION BY p.policy,p.rencnt ORDER BY p.endcnt)  AS min_comdat,
				MIN(p.trndat) OVER (PARTITION BY p.policy,p.rencnt ORDER BY p.endcnt)  AS min_trndat,
				p.trndat,
				p.name1,
				p.usrid AS usrid,
				p.poltyp,
				p.expdat,
				RANK() OVER	(PARTITION BY p.policy,p.rencnt ORDER BY p.endcnt DESC) AS is_current	
        FROM	AW_SRC.premium_hongkong.uwm100_delta AS p
	    WHERE   p.branch IN ('BR','KL','SU')  
		AND (CASE WHEN p.endcnt =0 and releas =0 THEN 0 ELSE 1 END) = 1 --include only released policies;		
		AND p.policy NOT IN (SELECT policy FROM AW_SRC.premium_hongkong.excluded_policies)
		--AND (p.trndat > DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat > DATEADD(day,-@days_tostage, GETDATE()))  
        AND EXISTS ( SELECT    1
                              FROM      #Postaq_claims c
                              WHERE     c.policy = p.policy
                                        AND c.rencnt = p.rencnt )
	    AND p.archived = 0
		
		) 
		INSERT INTO EDW_Staging.premium_hk.policy_postacquisition(policy,rencnt,endcnt_latest,cedco,agent,insref,min_comdat,trndat,name1,usrid,poltyp,policyCodeType,expdat)
		SELECT	policy,rencnt,endcnt_latest,cedco,agent,insref,ISNULL(min_comdat,min_trndat) AS min_comdat ,trndat,name1,usrid,poltyp,NULL AS policyCodeType,
				CASE WHEN poltyp IN ( 'CCA', 'CCC', 'CCG', 'CCS') then DATEADD(MONTH,12,min_trndat) ELSE expdat END AS expdat
		FROM post_acquisition
		WHERE is_current =1
		
		/**RI Policies*/


		UPDATE pp
		SET policyCodeType = 'FNP'
		FROM EDW_Staging.premium_hk.policy_postacquisition AS pp
		INNER JOIN AW_SRC.Premium_hongkong.uwm200_delta AS ri
		ON ri.policy = pp.policy  AND ri.rencnt = pp.rencnt AND pp.endcnt_latest = ri.endcnt
		WHERE ri.archived = 0
		AND NOT EXISTS (SELECT 1 FROM DM_DataStandard.premium.TreatyParticipantMapStatic AS tpms WHERE tpms.TreatyCode = ri.rico AND tpms.source_key = 7)
		AND NOT EXISTS (SELECT 1 FROM DM_DataStandard.premium.TreatyParticipantMapStatic AS tpms WHERE tpms.ParticipantCode = ri.rico AND tpms.source_key = 7)

		
    SET @vn_rows_processed = ROWCOUNT_BIG();


    /*Gather info for etl_controller*/

    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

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
        = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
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

END
