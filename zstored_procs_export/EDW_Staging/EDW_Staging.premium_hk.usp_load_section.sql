-- Database: EDW_Staging
-- Schema: premium_hk
-- Procedure: usp_load_section


CREATE PROCEDURE premium_hk.usp_load_section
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
				
		-- Identify MIP Novation policies 
        IF OBJECT_ID('tempdb.dbo.#novation_data') IS NOT NULL  
           DROP TABLE #novation_data;  
		
		SELECT DISTINCT policy
		INTO #novation_data
		FROM EDW_PREPROD..LOOKUP_PREMIUM_HK_BANK_MORTGAGE_INSURANCE
		WHERE Novated_Policy_Flag = 'Novated'

		TRUNCATE TABLE EDW_Staging.premium_hk.Section;

        BEGIN TRANSACTION; 

	
		INSERT INTO EDW_Staging.premium_hk.Section (PolicyCode,
		                     SectionCode,
		                     SectionName,
		                     SectionStatus,
		                     SectionType,
		                     SectionStartDate,
		                     source_key)
		SELECT    DISTINCT   p.policy + '_' + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode,
					LTRIM(RTRIM(p.policy)) + '_' + CAST(p.rencnt AS VARCHAR(3)) + '_' + UPPER(LTRIM(RTRIM(bus_c.class))) AS SectionCode,
					ISNULL(lob.SectionName, '') AS SectionName,
					'Current' AS SectionStatus,
					'-9999' AS SectionType,
					CAST(pa.min_comdat AS DATETIME) AS SectionStartDate,
					@source_key
		  FROM      AW_SRC.premium_hongkong.uwm100_delta AS p
		 INNER JOIN EDW_Staging.premium_hk.policy_postacquisition AS pa
			ON pa.policy       = p.policy
		   AND pa.rencnt       = p.rencnt
		   AND pa.endcnt_latest = p.endcnt
		  INNER JOIN      (   SELECT policy,
							   class,
							   rencnt,
							   MAX(endcnt) AS endcnt
						  FROM AW_SRC.premium_hongkong.uwm120_delta AS ud
						  WHERE archived = 0
						 GROUP BY policy,
								  class,
								  rencnt) bus_c
			ON bus_c.policy    = p.policy
		   --AND bus_c.endcnt    = p.endcnt
		   AND bus_c.rencnt    = p.rencnt
		  LEFT JOIN AW_SRC.premium_hongkong.xmm016 cls ON cls.class = bus_c.class /*AND cls.archived = p.archived*/
          LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = bus_c.class AND lob.source_key = @source_key
		 WHERE p.archived = 0
		 AND p.policy NOT IN (SELECT policy COLLATE DATABASE_DEFAULT FROM #novation_data) -- Exclude policy endorsements, additions, etc for MIP novated policies (Project Gold)


		  UNION ALL

			/* --Section Code for Facultative Policy --*/
			SELECT   DISTINCT
			        'RI_' + p.policy + '_'+ CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                    'RI_' + LTRIM(RTRIM(p.policy)) + '_'+ CAST(p.rencnt AS VARCHAR(3)) + '_'
                    + LTRIM(RTRIM(bus_c.class)) AS SectionCode ,
                    ISNULL(lob.SectionName, '') AS SectionName ,
                    'Current' AS SectionStatus ,
                    '-9999' AS SectionType ,
                    CAST(pa.min_comdat AS DATETIME) AS SectionStartDate,
					@source_key
		  FROM      AW_SRC.premium_hongkong.uwm100_delta AS p
		 INNER JOIN EDW_Staging.premium_hk.policy_postacquisition AS pa
			ON pa.policy       = p.policy
		   AND pa.rencnt       = p.rencnt
		   AND pa.endcnt_latest = p.endcnt
		  INNER JOIN      (   SELECT policy,
							   class,
							   rencnt,
							   MAX(endcnt) AS endcnt
						  FROM AW_SRC.premium_hongkong.uwm120_delta AS ud2
						 WHERE archived = 0
						 GROUP BY policy,
								  class,
								  rencnt) bus_c
			ON bus_c.policy    = p.policy
		   --AND bus_c.endcnt    = p.endcnt
		   AND bus_c.rencnt    = p.rencnt
		  LEFT JOIN AW_SRC.premium_hongkong.xmm016 cls ON cls.class = bus_c.class /*AND cls.archived = p.archived*/
          LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = bus_c.class AND lob.source_key = @source_key
		 WHERE p.archived = 0		 
		 AND pa.policyCodeType = 'FNP'

		   UNION ALL

		  /* --Section Code for Treaty Policy --*/
			SELECT DISTINCT		
				'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) AS PolicyCode ,
                 'PHK' + UPPER(CAST(tty.TreatyCode AS VARCHAR(20))) + '01' AS SectionCode ,
                 tty.TreatyName AS SectionName ,
                 'Current' AS SectionStatus ,
                 'Liability - Single Section' AS SectionType ,
                 CAST(tty.comdat AS DATETIME) AS SectionStartDate,
					@source_key
		  FROM   DM_DataStandard.premium.TreatyParticipantMapStatic AS tty
			 		LEFT JOIN AW_SRC.Premium_hongkong.uwm200_delta AS ri  ON tty.TreatyCode = ri.rico  AND ri.archived = 0
					LEFT JOIN EDW_Staging.premium_hk.policy_postacquisition AS pp ON ri.policy = pp.policy  AND ri.rencnt = pp.rencnt AND pp.endcnt_latest = ri.endcnt
			WHERE  tty.source_key = @source_key	 ;


		-- Update MIP novation and new business LOBs (Project Gold)
		UPDATE s
		SET s.SectionName = 'HK Standard Mortgage - Arch'
		FROM EDW_Staging.premium_hk.Section s
		JOIN #novation_data nov ON nov.policy COLLATE DATABASE_DEFAULT = CASE WHEN CHARINDEX('_', s.PolicyCode) > 0 THEN SUBSTRING(s.PolicyCode,0, CHARINDEX('_', s.PolicyCode)) ELSE s.PolicyCode END
				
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
