-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_STG_CBE_SECTION_premium_LB


CREATE PROCEDURE dbo.usp_load_STG_CBE_SECTION_premium_LB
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
		
		/*Set Source Key*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'PREMIUM LABUAN';
        
        DELETE  EDW_Staging.dbo.STG_CBE_Section_premium
        WHERE   source_key = @source_key; 
		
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
                a.PolicyCodeType ,
                rico = CASE WHEN PolicyCodeType = 'FNP' THEN NULL
                            ELSE a.rico
                       END
        INTO    #ri_policies
        FROM    ( SELECT    ri.policy ,
                            ri.rencnt ,
                            CASE WHEN tty.treaty IS NULL
                                 THEN 'FNP'
                                 ELSE 'TTY'
                            END AS PolicyCodeType ,
                            ri.rico ,
                            RANK() OVER ( PARTITION BY ri.policy, ri.rencnt ORDER BY ri.endcnt DESC ) AS is_current
                  FROM      AW_SRC.premium_labuan.uwm200 ri
                            INNER JOIN AW_SRC.premium_labuan.uwm100 p ON p.policy = ri.policy
                                                              AND p.rencnt = ri.rencnt
                                                              AND p.endcnt = ri.endcnt
							LEFT JOIN AW_SRC.premium_labuan.xmm025 tty ON tty.treaty = ri.rico
                  WHERE     p.branch = 'LB'
                            AND ISNULL(ri.deleted_flag, 0) != 1
                            AND ISNULL(p.deleted_flag, 0) != 1
                ) AS a
        WHERE   a.is_current = 1
                AND rico IS NOT NULL;
		
        INSERT  INTO EDW_Staging..STG_CBE_Section_premium
                ( PolicyCode ,
                  SectionCode ,
                  SectionName ,
                  SectionStatus ,
                  SectionType ,
                  SectionStartDate ,
                  source_key
                )
                SELECT  REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
                        REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        SectionName ,
                        SectionStatus ,
                        SectionType ,
                        SectionStartDate ,
                        @source_key
                FROM    ( SELECT    p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    LTRIM(RTRIM(p.policy)) + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + LTRIM(RTRIM(bus_c.class)) AS SectionCode ,
                                    ISNULL(lob.SectionName, '') AS SectionName ,
                                    'Current' AS SectionStatus ,
                                    '-9999' AS SectionType ,
                                    CAST(MIN(p.comdat) AS DATETIME) AS SectionStartDate
                          FROM      AW_SRC.premium_labuan.uwm100 p
                                    JOIN ( SELECT   policy ,
                                                    class ,
                                                    rencnt ,
                                                    MAX(endcnt) AS endcnt
                                           FROM     AW_SRC.premium_labuan.uwm120
                                           WHERE    ISNULL(deleted_flag, 0) != 1
                                           GROUP BY policy ,
                                                    class ,
                                                    rencnt
                                         ) bus_c ON bus_c.policy = p.policy
                                                    AND bus_c.endcnt = p.endcnt
                                                    AND bus_c.rencnt = p.rencnt
                                    LEFT JOIN AW_SRC.premium_labuan.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN AW_SRC.premium_labuan.xmm031 pc ON pc.poltyp = p.poltyp
                                    LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = bus_c.class
                                                              AND lob.source_key = @source_key
                          WHERE     1 = 1
                                    AND p.branch = 'LB'
                                    AND ISNULL(p.deleted_flag, 0) != 1
                          GROUP BY  p.policy ,
                                    p.rencnt ,
                                    bus_c.class ,
                                    lob.SectionName
                          UNION ALL
						  
						  /* --Section Code for Treaty Policy --*/
                          SELECT    'PLB' + UPPER(CAST(tty.treaty AS VARCHAR(20))) AS PolicyCode ,
                                    'PLB' + UPPER(CAST(tty.treaty AS VARCHAR(20))) + '01' AS SectionCode ,
                                    /*CASE WHEN cl.class = 'ECAR'                                          THEN 'CONTRACTORS ALL RISKS'                                          ELSE ISNULL(lob.SectionName, '')                                     END*/ 
									tty.trdes AS SectionName ,
                                    'Current' AS SectionStatus ,
                                    'Liability - Single Section' AS SectionType ,
                                    CAST(tty.comdat AS DATETIME) AS SectionStartDate
						  FROM     AW_SRC.premium_labuan.xmm025 tty 
                                    --LEFT JOIN AW_SRC.premium_labuan.TreatyClass cl ON cl.treaty = tty.treaty
                                    --LEFT JOIN AW_SRC.premium_labuan.xmm016 cls ON cls.class = cl.class
                                    --LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = cl.class
	                                --            AND lob.source_key = @source_key
                          WHERE     1 = 1
                                   -- AND t.PolicyCodeType = 'TTY'
                          UNION ALL

						  /* --Section Code for Facultative Policy --*/
                          SELECT    'RI_' + p.policy + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    'RI_' + LTRIM(RTRIM(p.policy)) + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + LTRIM(RTRIM(bus_c.class)) AS SectionCode ,
                                    ISNULL(lob.SectionName, '') AS SectionName ,
                                    'Current' AS SectionStatus ,
                                    '-9999' AS SectionType ,
                                    CAST(MIN(p.comdat) AS DATETIME) AS SectionStartDate
                          FROM      AW_SRC.premium_labuan.uwm100 p
                                    JOIN #ri_policies t ON p.policy = t.policy
                                                           AND p.rencnt = t.rencnt
                                    JOIN ( SELECT   policy ,
                                                    class ,
                                                    rencnt ,
                                                    MAX(endcnt) AS endcnt
                                           FROM     AW_SRC.premium_labuan.uwm120
                                           WHERE    ISNULL(deleted_flag, 0) != 1
                                           GROUP BY policy ,
                                                    class ,
                                                    rencnt
                                         ) bus_c ON bus_c.policy = p.policy
                                                    AND bus_c.endcnt = p.endcnt
                                                    AND bus_c.rencnt = p.rencnt
                                    LEFT JOIN AW_SRC.premium_labuan.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN AW_SRC.premium_labuan.xmm031 pc ON pc.poltyp = p.poltyp
                                    LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = bus_c.class
                                                              AND lob.source_key = @source_key
                          WHERE     1 = 1
                                    AND p.branch = 'LB'
                                    AND t.PolicyCodeType = 'FNP'
                                    AND ISNULL(p.deleted_flag, 0) != 1
                          GROUP BY  p.policy ,
                                    p.rencnt ,
                                    bus_c.class ,
                                    lob.SectionName
                        ) AS a;
				
        SET @vn_rows_processed = ROWCOUNT_BIG();

        UPDATE STATISTICS EDW_Staging..STG_CBE_Section_premium;					
				
/*Updating SECTIONSTARTDATE where com date is null for poltyp 'CSV'*/
		
        UPDATE  A
        SET     SectionStartDate = B.STARTDATE
        FROM    EDW_Staging.dbo.STG_CBE_Section_premium A
                INNER JOIN ( SELECT policy + '_' + CAST(rencnt AS VARCHAR(3)) AS POLICYCODE ,
                                    MIN(CAST(trndat AS DATE)) AS STARTDATE
                             FROM   AW_SRC.premium_labuan.uwm100
                             WHERE  ISNULL(comdat, '') = ''
                                    AND poltyp = 'CSV'
                                    AND ISNULL(deleted_flag, 0) != 1
                             GROUP BY policy + '_'
                                    + CAST(rencnt AS VARCHAR(3))
                           ) B ON A.PolicyCode = B.POLICYCODE
        WHERE   A.SectionStartDate IS NULL
                AND A.source_key = @source_key;
		
        UPDATE  A
        SET     SectionStartDate = B.STARTDATE
        FROM    EDW_Staging.dbo.STG_CBE_Section_premium A
                INNER JOIN ( SELECT ri.policy + '_'
                                    + CAST(ri.rencnt AS VARCHAR(3)) AS POLICYCODE ,
                                    MIN(CAST(p.trndat AS DATE)) AS STARTDATE
                             FROM   AW_SRC.premium_labuan.uwm100 p
                                    INNER JOIN #ri_policies ri ON ri.policy = p.policy
                                                              AND ri.rencnt = p.rencnt
                             WHERE  ISNULL(p.comdat, '') = ''
                                    AND p.poltyp = 'CSV'
                                    AND ISNULL(p.deleted_flag, 0) != 1
                             GROUP BY ri.policy + '_'
                                    + CAST(ri.rencnt AS VARCHAR(3))
                           ) B ON ( A.PolicyCode = 'RI_' + B.POLICYCODE )
        WHERE   A.SectionStartDate IS NULL
                AND A.source_key = @source_key;

        UPDATE  A
        SET     SectionStartDate = B.STARTDATE
        FROM    EDW_Staging.dbo.STG_CBE_Section_premium A
                INNER JOIN ( SELECT ri.policy + '_'
                                    + CAST(ri.rencnt AS VARCHAR(3)) AS POLICYCODE ,
                                    MIN(CAST(p.trndat AS DATE)) AS STARTDATE
                             FROM   AW_SRC.premium_labuan.uwm100 p
                                    INNER JOIN #ri_policies ri ON ri.policy = p.policy
                                                              AND ri.rencnt = p.rencnt
                             WHERE  ISNULL(p.comdat, '') = ''
                                    AND p.poltyp = 'CSV'
                                    AND ISNULL(p.deleted_flag, 0) != 1
                             GROUP BY ri.policy + '_'
                                    + CAST(ri.rencnt AS VARCHAR(3))
                           ) B ON ( A.PolicyCode = 'RI_TTY_' + B.POLICYCODE )
        WHERE   A.SectionStartDate IS NULL
                AND A.source_key = @source_key;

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

