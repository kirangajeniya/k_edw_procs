-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_additional_section_fields_SG


CREATE PROCEDURE dbo.usp_load_additional_section_fields_SG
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
        
        DELETE  EDW_Staging.dbo.ADDITIONAL_SECTION_FIELDS
        WHERE   source_key = @source_key; 


	/*--Delta load - Number of days to stage--*/
        DECLARE @days_tostage INT;
        SELECT  @days_tostage = control_value_int
        FROM    EDW_PREPROD.edw2.build_control
        WHERE   control_name = 'premium_days_to_stage';

/* Create dataset to list the facultative and treaty policies in uwm200 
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
                        a.PolicyCodeType  ,
						rico = CASE WHEN PolicyCodeType = 'FNP' THEN NULL
									ELSE a.rico
							   END
                INTO    #ri_policies
                FROM    ( SELECT    ri.policy ,
                                    ri.rencnt ,
                                    --ri.rico ,
                                    --ri.csftq ,
                                    CASE WHEN csftq IN ( 'C', 'D', 'F', '' )
                                         THEN 'FNP'
                                         ELSE 'TTY'
                                    END AS PolicyCodeType ,
									ri.rico ,
                                    RANK() OVER ( PARTITION BY ri.policy, ri.rencnt ORDER BY ri.endcnt DESC ) AS is_current
                          FROM      AW_SRC.premium_singapore.uwm200 ri
                                    INNER JOIN AW_SRC.premium_singapore.uwm100 p ON p.policy = ri.policy
																				    AND p.rencnt = ri.rencnt
																				    AND p.endcnt = ri.endcnt
                          WHERE     p.branch = 'SB'
									AND ISNULL(ri.deleted_flag, 0) != 1
									AND ISNULL(p.deleted_flag, 0) != 1
                        ) AS a
                WHERE   a.is_current = 1
				AND rico IS NOT NULL;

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
                    LEFT JOIN AW_SRC.premium_singapore.clm130 gp ON c.claim = gp.claim
					LEFT JOIN AW_SRC.premium_singapore.clm131 gr ON c.claim = gr.claim
					LEFT JOIN AW_SRC.premium_singapore.clm301 cp ON c.claim = cp.claim
			WHERE	(
					CAST(c.entdat AS DATE) >= '2015-04-01'
                    OR CAST(ISNULL(gp.trndat,gp.entdat) AS DATE) >= '2015-04-01'
                    OR CAST(ISNULL(gr.trndat,gr.entdat) AS DATE) >= '2015-04-01'
                    OR CAST(ISNULL(cp.trndat,cp.entdat) AS DATE) >= '2015-04-01'
					);
		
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
        WHERE   ( dbo.IsNullOrBlank(p.comdat, p.trndat) >= '2015-04-01'
                  OR p.trndat >= '2015-04-01'
                  OR p.expdat >= '2015-04-01'
                  OR EXISTS ( SELECT    policy
                              FROM      #CLMENTRY c
                              WHERE     c.policy = p.policy
                                        AND c.rencnt = p.rencnt )
                );

		CREATE INDEX temp ON #postacquisition_policy(policy,rencnt) ;
				

        INSERT  INTO EDW_Staging.dbo.ADDITIONAL_SECTION_FIELDS
                ( POLICYCODE ,
                  SECTIONCODE ,
                  BusinessClass ,
                  source_key
                )
                SELECT  REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        BusinessClass ,
                        @source_key
                FROM    ( SELECT    p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    LTRIM(RTRIM(p.policy)) + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + LTRIM(RTRIM(bus_c.class)) AS SectionCode ,
                                    bus_c.class AS BusinessClass
                          FROM      AW_SRC.premium_singapore.uwm100 p
									INNER JOIN #postacquisition_policy pa ON pa.policy = p.policy AND pa.rencnt = p.rencnt
                                    JOIN ( SELECT   policy ,
                                                    class ,
                                                    rencnt ,
                                                    MAX(endcnt) AS endcnt
                                           FROM     AW_SRC.premium_singapore.uwm120
										   WHERE	ISNULL(deleted_flag, 0) != 1
                                           GROUP BY policy ,
                                                    class ,
                                                    rencnt
                                         ) bus_c ON bus_c.policy = p.policy
                                                    AND bus_c.endcnt = p.endcnt
                                                    AND bus_c.rencnt = p.rencnt
                                    LEFT JOIN AW_SRC.premium_singapore.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN AW_SRC.premium_singapore.xmm031 pc ON pc.poltyp = p.poltyp
                                    LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = bus_c.class AND lob.source_key=@source_key
                          WHERE     1 = 1
                                    AND p.branch = 'SB'
									AND ISNULL(p.deleted_flag, 0) != 1
									AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                          UNION ALL
						  
						  /* --Section Code for Treaty Policy --*/

						  SELECT    DISTINCT
									'PSG' + UPPER(CAST(tty.treaty AS VARCHAR(20))) AS PolicyCode ,
                                    'PSG' + UPPER(CAST(tty.treaty AS VARCHAR(20))) + '01' AS SectionCode ,
                                    '' AS BusinessClass
                          FROM      AW_SRC.premium_singapore.uwm100 p
									INNER JOIN #postacquisition_policy pa ON pa.policy = p.policy AND pa.rencnt = p.rencnt
                                    JOIN #ri_policies t ON p.policy = t.policy and p.rencnt = t.rencnt
									INNER JOIN AW_SRC.premium_singapore.xmm025 tty ON t.rico = tty.treaty
                          WHERE     1 = 1
                                    AND p.branch = 'SB'
									and t.PolicyCodeType = 'TTY'
									AND ISNULL(p.deleted_flag, 0) != 1
									AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))

                          UNION ALL

						  /* --Section Code for Facultative Policy --*/
                          SELECT    'RI_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    'RI_' + LTRIM(RTRIM(p.policy)) + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + LTRIM(RTRIM(bus_c.class)) AS SectionCode ,
                                    bus_c.class AS BusinessClass
                          FROM      AW_SRC.premium_singapore.uwm100 p
									INNER JOIN #postacquisition_policy pa ON pa.policy = p.policy AND pa.rencnt = p.rencnt
                                    JOIN #ri_policies t ON p.policy = t.policy
                                                           AND p.rencnt = t.rencnt
                                    JOIN ( SELECT   policy ,
                                                    class ,
                                                    rencnt ,
                                                    MAX(endcnt) AS endcnt
                                           FROM     AW_SRC.premium_singapore.uwm120
										   WHERE	ISNULL(deleted_flag, 0) != 1
                                           GROUP BY policy ,
                                                    class ,
                                                    rencnt
                                         ) bus_c ON bus_c.policy = p.policy
                                                    AND bus_c.endcnt = p.endcnt
                                                    AND bus_c.rencnt = p.rencnt
                                    LEFT JOIN AW_SRC.premium_singapore.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN AW_SRC.premium_singapore.xmm031 pc ON pc.poltyp = p.poltyp
                                    LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = bus_c.class AND lob.source_key=@source_key
                          WHERE     1 = 1
                                    AND p.branch = 'SB'
                                    AND t.PolicyCodeType = 'FNP'
									AND ISNULL(p.deleted_flag, 0) != 1
									AND (p.trndat >= DATEADD(day,-@days_tostage, GETDATE()) OR p.reldat >= DATEADD(day,-@days_tostage, GETDATE()))
                        ) AS a;
                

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
