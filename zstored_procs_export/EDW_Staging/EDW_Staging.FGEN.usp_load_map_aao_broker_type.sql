-- Database: EDW_Staging
-- Schema: FGEN
-- Procedure: usp_load_map_aao_broker_type


CREATE PROCEDURE FGEN.usp_load_map_aao_broker_type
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

		TRUNCATE TABLE EDW_Staging.FGEN.map_aao_broker_type;

		INSERT INTO EDW_Staging.FGEN.map_aao_broker_type
								(
									 company_code
									,company_name
									,broker_type_code
									,broker_type
									,role
									,role_description
								)			
		SELECT 
			 company_code
			,company_name
			,CASE WHEN broker_type_code = '' OR broker_type_code IS NULL THEN 'Uncoded' ELSE broker_type_code END AS broker_type_code
			,CASE WHEN broker_type = '' OR broker_type IS NULL THEN 'Uncoded' ELSE broker_type END AS broker_type
			,[role]
			,[role_description]
			
		FROM
			(
				SELECT 
						DISTINCT
							'FSG' + p.IUWP1_ACC_CD AS company_code, 
							brk.FULL_NAME AS company_name, 														
							CASE 
								WHEN brk.role like '%AG%' THEN (CASE WHEN (LTRIM(RTRIM(agent.SERV_AGENT)) = '' OR agent.SERV_AGENT IS NULL) THEN 'AG' ELSE agent.SERV_AGENT END)
								WHEN brk.role like '%AO%' THEN (CASE WHEN (LTRIM(RTRIM(agency.ORG_CODE)) = '' OR agency.ORG_CODE IS NULL) THEN 'AO' ELSE agency.ORG_CODE END)
							END 
							AS broker_type_code,
							CASE 
								WHEN brk.role like '%AG%' THEN (CASE WHEN (LTRIM(RTRIM(agent_code.IAXMC_CD_DC)) = '' OR agent_code.IAXMC_CD_DC IS NULL) THEN 'Agent' ELSE agent_code.IAXMC_CD_DC END)
								WHEN brk.role like '%AO%' THEN (CASE WHEN (LTRIM(RTRIM(agency_code.IAXMC_CD_DC)) = '' OR agency_code.IAXMC_CD_DC IS NULL) THEN 'Agency' ELSE agency_code.IAXMC_CD_DC END)
							END 
							AS broker_type,							
							ISNULL(prs.USER_DEF_ROLE, 'Uncoded') AS [role],
							ISNULL(prs.USER_DEF_ROLE_DESC, 'Uncoded') AS [role_description]						
				FROM 
					AW_SRC.FGEN_SG.IUMPL1A AS p WITH (NOLOCK)
					LEFT OUTER JOIN AW_SRC.FGEN_SG.PARTY AS brk WITH (NOLOCK) ON brk.PARTYID = p.IUWP1_ACC_CD
					LEFT OUTER JOIN AW_SRC.FGEN_SG.PARTY_INTRM_HIST AS agent  WITH (NOLOCK) ON agent.PARTYID = p.IUWP1_ACC_CD AND agent.SCN = ( SELECT MAX(SCN) FROM AW_SRC.FGEN_SG.PARTY_INTRM_HIST agent2 WHERE agent2.PARTYID = agent.PARTYID)
					LEFT OUTER JOIN AW_SRC.FGEN_SG.PARTY_CORP_HIST AS agency  WITH (NOLOCK) ON agency.PARTYID = p.IUWP1_ACC_CD AND agency.SCN = ( SELECT MAX(SCN) FROM AW_SRC.FGEN_SG.PARTY_CORP_HIST agency2 WHERE agency2.PARTYID = agency.PARTYID)
					LEFT OUTER JOIN AW_SRC.FGEN_SG.IAXMMCCD AS agent_code WITH (NOLOCK) ON agent_code.IAXMC_CD = agent.SERV_AGENT  AND agent_code.IAXMC_TP = 'CHTP'	
					LEFT OUTER JOIN AW_SRC.FGEN_SG.IAXMMCCD AS agency_code WITH (NOLOCK) ON agency_code.IAXMC_CD = agency.ORG_CODE  AND agency_code.IAXMC_TP = 'CHTP'	
					LEFT OUTER JOIN AW_SRC.FGEN_SG.PARTY_ROLE_SETUP AS prs WITH (NOLOCK) ON prs.USER_DEF_ROLE = brk.ROLE
			) AS sg

		UNION ALL

		SELECT 
			 company_code
			,company_name
			,CASE WHEN broker_type_code = '' OR broker_type_code IS NULL THEN 'Uncoded' ELSE broker_type_code END AS broker_type_code
			,CASE WHEN broker_type = '' OR broker_type IS NULL THEN 'Uncoded' ELSE broker_type END AS broker_type
			,[role]
			,[role_description]
			
		FROM
			(
				SELECT 
						DISTINCT
							'FHK' + p.IUWP1_ACC_CD AS company_code, 
							brk.FULL_NAME AS company_name, 														
							CASE 
								WHEN brk.role like '%AG%' THEN (CASE WHEN (LTRIM(RTRIM(agent.SERV_AGENT)) = '' OR agent.SERV_AGENT IS NULL) THEN 'AG' ELSE agent.SERV_AGENT END)
								WHEN brk.role like '%AO%' THEN (CASE WHEN (LTRIM(RTRIM(agency.ORG_CODE)) = '' OR agency.ORG_CODE IS NULL) THEN 'AO' ELSE agency.ORG_CODE END)
							END 
							AS broker_type_code,
							CASE 
								WHEN brk.role like '%AG%' THEN (CASE WHEN (LTRIM(RTRIM(agent_code.IAXMC_CD_DC)) = '' OR agent_code.IAXMC_CD_DC IS NULL) THEN 'Agent' ELSE agent_code.IAXMC_CD_DC END)
								WHEN brk.role like '%AO%' THEN (CASE WHEN (LTRIM(RTRIM(agency_code.IAXMC_CD_DC)) = '' OR agency_code.IAXMC_CD_DC IS NULL) THEN 'Agency' ELSE agency_code.IAXMC_CD_DC END)
							END 
							AS broker_type,							
							ISNULL(prs.USER_DEF_ROLE, 'Uncoded') AS [role],
							ISNULL(prs.USER_DEF_ROLE_DESC, 'Uncoded') AS [role_description]										
				FROM 
					AW_SRC.FGEN_HK.IUMPL1A AS p WITH (NOLOCK)
					LEFT OUTER JOIN AW_SRC.FGEN_HK.PARTY AS brk WITH (NOLOCK) ON brk.PARTYID = p.IUWP1_ACC_CD
					LEFT OUTER JOIN AW_SRC.FGEN_HK.PARTY_INTRM_HIST AS agent  WITH (NOLOCK) ON agent.PARTYID = p.IUWP1_ACC_CD AND agent.SCN = ( SELECT MAX(SCN) FROM AW_SRC.FGEN_HK.PARTY_INTRM_HIST agent2 WHERE agent2.PARTYID = agent.PARTYID)
					LEFT OUTER JOIN AW_SRC.FGEN_HK.PARTY_CORP_HIST AS agency  WITH (NOLOCK) ON agency.PARTYID = p.IUWP1_ACC_CD AND agency.SCN = ( SELECT MAX(SCN) FROM AW_SRC.FGEN_HK.PARTY_CORP_HIST agency2 WHERE agency2.PARTYID = agency.PARTYID)
					LEFT OUTER JOIN AW_SRC.FGEN_HK.IAXMMCCD AS agent_code WITH (NOLOCK) ON agent_code.IAXMC_CD = agent.SERV_AGENT  AND agent_code.IAXMC_TP = 'CHTP'	
					LEFT OUTER JOIN AW_SRC.FGEN_HK.IAXMMCCD AS agency_code WITH (NOLOCK) ON agency_code.IAXMC_CD = agency.ORG_CODE  AND agency_code.IAXMC_TP = 'CHTP'	
					LEFT OUTER JOIN AW_SRC.FGEN_HK.PARTY_ROLE_SETUP AS prs WITH (NOLOCK) ON prs.USER_DEF_ROLE = brk.ROLE
				
			) AS hk
						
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

