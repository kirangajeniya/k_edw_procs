-- Database: EDW_Staging
-- Schema: premium_sg
-- Procedure: usp_load_postacquisition_policy


CREATE PROCEDURE premium_sg.usp_load_postacquisition_policy
AS 

    SET NOCOUNT ON
	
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

		DECLARE @days_tostage INT;
        SELECT  @days_tostage = control_value_int
        FROM    EDW_PREPROD.edw2.build_control
        WHERE   control_name = 'premium_days_to_stage';

		TRUNCATE TABLE EDW_Staging.premium_sg.policy_postacquisition ;

		--policy data in the recent few days--
		INSERT INTO EDW_Staging.premium_sg.policy_postacquisition 
		(policy,rencnt,endcnt_latest)

		SELECT  DISTINCT
				policy AS policy ,
                rencnt AS rencnt ,
				MAX(p.endcnt) OVER (PARTITION BY p.policy,p.rencnt) AS endcnt_latest
        FROM    AW_SRC.premium_singapore.uwm100 p
        WHERE  	(trndat > DATEADD(day,-@days_tostage, GETDATE()) OR reldat > DATEADD(day,-@days_tostage, GETDATE()))
				AND (CASE WHEN endcnt =0 and releas =0 THEN 0 ELSE 1 END) = 1
				AND (ISNULL(p.comdat, p.trndat) >= '2015-04-01'  OR p.trndat >= '2015-04-01' OR p.expdat >= '2015-04-01' )
				AND p.branch = 'SB'
				AND ISNULL(p.deleted_flag,0) = 0
		
		SET @vn_rows_processed = ROWCOUNT_BIG();

		
		--incoming claims policies which are not in edw yet--
		INSERT INTO EDW_Staging.premium_sg.policy_postacquisition
		(policy,rencnt,endcnt_latest)
		SELECT  DISTINCT  
				c.policy ,  
                c.rencnt ,
				MAX(sp.endcnt) OVER (PARTITION BY c.policy,c.rencnt) AS endcnt_latest
		FROM    AW_SRC.premium_singapore.clm100 c  
				LEFT JOIN EDW_PREPROD.cognos.att_plcy p ON p.plcy_cd = c.policy+'_'+CAST(c.rencnt AS VARCHAR(3))
				INNER JOIN AW_SRC.premium_singapore.uwm100 sp ON sp.policy= c.policy AND sp.rencnt = c.rencnt AND sp.releas=1
		WHERE	
				(
				EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm130 gp WHERE c.claim = gp.claim AND CAST(ISNULL(gp.trndat,gp.entdat) AS DATE) >= '2015-04-01')
				OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm131 gr WHERE c.claim = gr.claim AND CAST(ISNULL(gr.trndat,gr.entdat) AS DATE) >= '2015-04-01')
				OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm301 cp WHERE c.claim = cp.claim AND CAST(ISNULL(cp.trndat,cp.entdat) AS DATE) >= '2015-04-01')
				OR EXISTS (SELECT 1 FROM AW_SRC.premium_singapore.clm300 cr WHERE c.claim = cr.claim AND CAST(cr.entdat AS DATE) >= '2015-04-01')
				OR CAST(c.entdat AS DATE) >= '2015-04-01'
				)
				AND p.be_id IS NULL
				AND NOT EXISTS (SELECT 1 FROM EDW_Staging.premium_sg.policy_postacquisition pa WHERE pa.policy = c.policy AND pa.rencnt = c.rencnt)
		
		--claims getting Re-opened without any financial transaction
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
							AND c.entdat >= DATEADD(day,-@days_tostage, GETDATE())
					) cs
			WHERE	cs.is_latest=1
					AND cs.clstat IN ('O','R')
		)

		INSERT INTO EDW_Staging.premium_sg.policy_postacquisition
		(policy,rencnt,endcnt_latest)

		SELECT  DISTINCT  
				c.policy ,  
                c.rencnt ,
				MAX(u.endcnt) OVER (PARTITION BY c.policy,c.rencnt) AS endcnt_latest
		FROM    AW_SRC.premium_singapore.clm100 c  
				INNER JOIN AW_SRC.premium_singapore.uwm100 u ON u.policy = c.policy AND u.rencnt = c.rencnt
				INNER JOIN open_claims oc ON oc.claim = c.claim
		WHERE	
				NOT EXISTS (SELECT 1 FROM EDW_Staging.premium_sg.policy_postacquisition pa WHERE pa.policy = c.policy AND pa.rencnt = c.rencnt)

		--update policy attributes

		;WITH post_acquisition AS 
		(
        SELECT  p.policy AS policy,
                p.rencnt AS rencnt,
				p.endcnt AS endcnt_latest,
				p.cedco AS cedco,
				p.agent,
				p.insref,
				MIN(p.comdat) OVER (PARTITION BY p.policy,p.rencnt )  AS min_comdat,
				MIN(p.trndat) OVER (PARTITION BY p.policy,p.rencnt )  AS min_trndat,
				p.name1,
				p.usrid AS usrid,
				RANK() OVER	(PARTITION BY p.policy,p.rencnt ORDER BY p.endcnt DESC) AS is_current	
        FROM	AW_SRC.premium_singapore.uwm100 p
				INNER JOIN EDW_Staging.premium_sg.policy_postacquisition pa ON pa.policy = p.policy AND pa.rencnt = p.rencnt
	    WHERE   p.branch = 'SB'
				AND ISNULL(p.deleted_flag,0)!=1
				AND (CASE WHEN p.endcnt =0 and releas =0 THEN 0 ELSE 1 END) = 1
		)
		
		UPDATE	f
		SET		f.cedco = cte.cedco ,
				f.agent = cte.agent ,
				f.insref = cte.insref ,
				f.min_comdat = cte.min_comdat ,
				f.trndat = cte.min_trndat,
				f.name1 = cte.name1 ,
				f.usrid = cte.usrid 
		FROM	EDW_Staging.premium_sg.policy_postacquisition f
				INNER JOIN post_acquisition cte ON cte.policy = f.policy AND cte.rencnt = f.rencnt
		WHERE	
				cte.is_current = 1


		--load policy section detail for gst rows based on top premium by policy level
		 ;WITH max_prem
		 AS
			(
			SELECT ROW_NUMBER() OVER(PARTITION BY m.policy,m.rencnt  ORDER BY r.prem_r desc) cnt,m.policy,m.rencnt,
					'Risk--->' typ, r.class, r.prfcde  
			FROM aw_src.premium_singapore.uwm100  AS m
					INNER JOIN EDW_Staging.premium_sg.policy_postacquisition pa ON m.policy = pa.policy AND m.rencnt = pa.rencnt
					LEFT JOIN aw_src.premium_singapore.uwm120  r
								ON m.policy = r.policy AND m.rencnt = r.rencnt AND m.endcnt = r.endcnt
			WHERE   (CASE WHEN m.endcnt =0 and releas =0 THEN 0 ELSE 1 END) = 1 
			AND (m.prem_t != 0 OR (m.com1_t+ m.com2_t + m.com3_t+m.com4_t) != 0)  
			AND ISNULL(m.deleted_flag,0)=0 AND ISNULL(r.deleted_flag,0)=0
			) 
			INSERT premium_sg.gst_section_detail(policy,class,prfcde)
			SELECT max_prem.policy+'_'+CAST(max_prem.rencnt AS VARCHAR(20)),max_prem.class,max_prem.prfcde 
			FROM max_prem AS max_prem 
			WHERE max_prem.cnt = 1
			AND NOT EXISTS (SELECT 1 FROM EDW_Staging.premium_sg.gst_section_detail e WHERE e.policy = max_prem.policy + '_' + CAST(max_prem.rencnt AS VARCHAR(10))  )
			GROUP BY max_prem.policy+'_'+CAST(max_prem.rencnt AS VARCHAR(20)) ,max_prem.class,max_prem.prfcde
		 
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
								
		/*Gather info for etl_controller*/
			
        --SET @vn_rows_processed = ROWCOUNT_BIG()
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

        SET @vs_user_message = 'Error: Loading table_name between '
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

