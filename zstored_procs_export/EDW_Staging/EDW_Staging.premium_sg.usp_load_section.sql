-- Database: EDW_Staging
-- Schema: premium_sg
-- Procedure: usp_load_section


CREATE PROCEDURE premium_sg.usp_load_section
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
		DECLARE @source_key TINYINT
		SELECT @source_key = source_key 
		FROM insight.dbo.sources WHERE source_name = 'PREMIUM SINGAPORE';
        
		TRUNCATE TABLE EDW_Staging.premium_sg.section ;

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
                                    CASE WHEN tty.treaty IS NULL
                                         THEN 'FNP'
                                         ELSE 'TTY'
                                    END AS PolicyCodeType ,
									ri.rico ,
                                    RANK() OVER ( PARTITION BY ri.policy, ri.rencnt ORDER BY ri.endcnt DESC ) AS is_current
                          FROM      AW_SRC.premium_singapore.uwm200 ri
									INNER JOIN EDW_Staging.premium_sg.policy_postacquisition pa ON pa.policy = ri.policy AND pa.rencnt = ri.rencnt
                                    INNER JOIN AW_SRC.premium_singapore.uwm100 p ON p.policy = ri.policy
																				    AND p.rencnt = ri.rencnt
																				    AND p.endcnt = ri.endcnt
									LEFT JOIN AW_SRC.premium_singapore.xmm025 tty ON tty.treaty = ri.rico
                          WHERE     p.branch = 'SB'
									AND ISNULL(ri.deleted_flag, 0) != 1
									AND ISNULL(p.deleted_flag, 0) != 1
                        ) AS a
                WHERE   a.is_current = 1
						AND rico IS NOT NULL;

		

/*--Create dataset to list the XOL Policies policies --
          IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#XolPolicies') )
            DROP  TABLE #XolPolicies;

			SELECT DISTINCT 
				CededPolicyNumber,
				CededPolicyName, 
				InceptDate,
				ExpiryDate,
				Xol_Claims.csftq					
			INTO
				#XolPolicies
			FROM
			(
				SELECT 
					UPPER(LTRIM(RTRIM(xol1no))) AS CededPolicyNumber,
					UPPER(LTRIM(RTRIM(xol1na))) AS CededPolicyName, 
					comdat AS InceptDate,
					expdat AS ExpiryDate
				FROM (
					SELECT xol1no,xol1na, comdat,expdat, RANK() OVER (PARTITION BY xol1no ORDER BY poltyp DESC) as Rnk
					FROM AW_SRC.premium_singapore.xmm068
					WHERE ISNULL(xol1no,'') <>''
					) a
					WHERE a.rnk = 1
				UNION
				SELECT 
					UPPER(LTRIM(RTRIM(xol2no))) AS CededPolicyNumber,
					UPPER(LTRIM(RTRIM(xol2na))) AS CededPolicyName, 
					comdat AS InceptDate,
					expdat AS ExpiryDate
				FROM (
					SELECT xol2no,xol2na, comdat,expdat, RANK() OVER (PARTITION BY xol2no ORDER BY xol1no desc, poltyp DESC,xol3no  DESC) as Rnk
					FROM AW_SRC.premium_singapore.xmm068
					WHERE ISNULL(xol2no,'') <>''
					) b
					where b.rnk = 1
				UNION
				SELECT 
					UPPER(LTRIM(RTRIM(xol3no))) AS CededPolicyNumber,
					UPPER(LTRIM(RTRIM(xol3na))) AS CededPolicyName, 
					comdat AS InceptDate,
					expdat AS ExpiryDate
				FROM (
					SELECT xol3no,xol3na, comdat,expdat, RANK() OVER (PARTITION BY xol3no ORDER BY xol1no desc, poltyp DESC,xol2no  DESC) as Rnk
					FROM AW_SRC.premium_singapore.xmm068
					WHERE ISNULL(xol3no,'') <>''
					) b
					where b.rnk = 1
			) XOL_PolList
			JOIN AW_SRC.premium_singapore.Clm101 AS Xol_Claims ON XOL_PolList.CededPolicyNumber=Xol_Claims.xolno
		WHERE
			Xol_Claims.trndat>='2015-04-01';
*/


				
        INSERT  INTO EDW_Staging.premium_sg.section
                ( PolicyCode ,
                  SectionCode ,
                  SectionName ,
                  SectionStatus ,
                  SectionType ,
                  SectionStartDate,
				  source_key
                )
                SELECT  REPLACE(PolicyCode, ' ', '') AS PolicyCode ,
						REPLACE(SectionCode, ' ', '') AS SectionCode ,
                        SectionName ,
                        SectionStatus ,
                        SectionType ,
                        SectionStartDate,
						@source_key
                FROM    ( SELECT    p.policy + '_'  + CAST(p.rencnt AS VARCHAR(3)) AS PolicyCode ,
                                    LTRIM(RTRIM(p.policy)) + '_'
                                    + CAST(p.rencnt AS VARCHAR(3)) + '_'
                                    + LTRIM(RTRIM(bus_c.class)) AS SectionCode ,
                                    ISNULL(lob.SectionName, '') AS SectionName ,
                                    'Current' AS SectionStatus ,
                                    '-9999' AS SectionType ,
                                    CAST(MIN(p.comdat) AS DATETIME) AS SectionStartDate
                          FROM      AW_SRC.premium_singapore.uwm100 p
									INNER JOIN EDW_Staging.premium_sg.policy_postacquisition pa ON pa.policy = p.policy AND pa.rencnt = p.rencnt
                                    JOIN ( SELECT   r.policy ,
                                                    r.class ,
                                                    r.rencnt ,
                                                    MAX(r.endcnt) AS endcnt
                                           FROM     AW_SRC.premium_singapore.uwm120 r
													INNER JOIN EDW_Staging.premium_sg.policy_postacquisition pa ON pa.policy = r.policy AND pa.rencnt = r.rencnt
										   WHERE	ISNULL(deleted_flag, 0) != 1
                                           GROUP BY r.policy ,
                                                    r.class ,
                                                    r.rencnt
                                         ) bus_c ON bus_c.policy = p.policy
                                                    AND bus_c.endcnt = p.endcnt
                                                    AND bus_c.rencnt = p.rencnt
                                    LEFT JOIN AW_SRC.premium_singapore.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN AW_SRC.premium_singapore.xmm031 pc ON pc.poltyp = p.poltyp
                                    LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = bus_c.class AND lob.source_key = @source_key
                          WHERE     1 = 1
                                    AND p.branch = 'SB'
									AND ISNULL(p.deleted_flag, 0) != 1
                          GROUP BY  p.policy ,
                                    p.rencnt ,
                                    bus_c.class ,
                                    lob.SectionName
                          
						  UNION ALL
						  
						  /* --Section Code for Treaty Policy --*/
						  SELECT    DISTINCT
									'PSG' + UPPER(CAST(tty.treaty AS VARCHAR(20))) AS PolicyCode ,
                                    'PSG' + UPPER(CAST(tty.treaty AS VARCHAR(20))) + '01' AS SectionCode ,
                                    tty.trdes AS SectionName ,
                                    'Current' AS SectionStatus ,
                                    'Liability - Single Section' AS SectionType ,
                                    CAST(tty.comdat AS DATETIME) AS SectionStartDate
                          FROM      AW_SRC.premium_singapore.uwm100 p
									INNER JOIN EDW_Staging.premium_sg.policy_postacquisition pa ON pa.policy = p.policy AND pa.rencnt = p.rencnt
                                    INNER JOIN #ri_policies t ON p.policy = t.policy and p.rencnt = t.rencnt
									INNER JOIN AW_SRC.premium_singapore.xmm025 tty ON t.rico = tty.treaty
                          WHERE     1 = 1
                                    AND p.branch = 'SB'
									and t.PolicyCodeType = 'TTY'
									AND ISNULL(p.deleted_flag, 0) != 1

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
                          FROM      AW_SRC.premium_singapore.uwm100 p
									INNER JOIN EDW_Staging.premium_sg.policy_postacquisition pa ON pa.policy = p.policy AND pa.rencnt = p.rencnt
                                    INNER JOIN #ri_policies t ON p.policy = t.policy
														   and p.rencnt = t.rencnt
									INNER JOIN ( SELECT   r.policy ,
                                                    r.class ,
                                                    r.rencnt ,
                                                    MAX(r.endcnt) AS endcnt
                                           FROM     AW_SRC.premium_singapore.uwm120 r
													INNER JOIN EDW_Staging.premium_sg.policy_postacquisition pa ON pa.policy = r.policy AND pa.rencnt = r.rencnt
										   WHERE	ISNULL(deleted_flag, 0) != 1
                                           GROUP BY r.policy ,
                                                    r.class ,
                                                    r.rencnt
                                         ) bus_c ON bus_c.policy = p.policy
                                                    AND bus_c.endcnt = p.endcnt
                                                    AND bus_c.rencnt = p.rencnt
                                    LEFT JOIN AW_SRC.premium_singapore.xmm016 cls ON cls.class = bus_c.class
                                    LEFT JOIN AW_SRC.premium_singapore.xmm031 pc ON pc.poltyp = p.poltyp
                                    LEFT JOIN DM_DataStandard.premium.MAP_PREMIUM_LOB lob ON lob.SectionCode = bus_c.class AND lob.source_key = @source_key
                          WHERE     1 = 1
                                    AND p.branch = 'SB'
									and t.PolicyCodeType = 'FNP'
									AND ISNULL(p.deleted_flag, 0) != 1
                          GROUP BY  p.policy ,
                                    p.rencnt ,
                                    bus_c.class ,
                                    lob.SectionName

						  
                        ) AS a;
						
        SET @vn_rows_processed = ROWCOUNT_BIG();

        UPDATE STATISTICS EDW_Staging.premium_sg.section;	

/*Updating SECTIONSTARTDATE where com date is null for poltyp 'CSV'*/

        UPDATE  A
        SET     SectionStartDate = B.STARTDATE
        FROM    EDW_Staging.premium_sg.section A
                INNER JOIN ( SELECT policy + '_' + CAST(rencnt AS VARCHAR(3)) AS POLICYCODE ,
                                    MIN(CAST(trndat AS DATE)) AS STARTDATE
                             FROM   AW_SRC.premium_singapore.uwm100
									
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
        FROM    EDW_Staging.premium_sg.section A
                INNER JOIN ( SELECT ri.policy + '_' + CAST(ri.rencnt AS VARCHAR(3)) AS POLICYCODE ,
                                    MIN(CAST(p.trndat AS DATE)) AS STARTDATE
                             FROM   AW_SRC.premium_singapore.uwm100 p
									inner join #ri_policies ri on ri.policy = p.policy
																  AND ri.rencnt = p.rencnt
                             WHERE  ISNULL(p.comdat, '') = ''
                                    AND p.poltyp = 'CSV'
									AND ISNULL(p.deleted_flag, 0) != 1
                             GROUP BY ri.policy + '_'
                                    + CAST(ri.rencnt AS VARCHAR(3))
                           ) B ON (A.PolicyCode = 'RI_' + B.Policycode)
        WHERE   A.SectionStartDate IS NULL
				AND A.source_key = @source_key;
/*
		UPDATE  A
        SET     SectionStartDate = B.STARTDATE
        FROM    EDW_Staging.premium_sg.section A
                INNER JOIN ( SELECT ri.policy + '_' + CAST(ri.rencnt AS VARCHAR(3)) AS POLICYCODE ,
                                    MIN(CAST(p.trndat AS DATE)) AS STARTDATE
                             FROM   AW_SRC.premium_singapore.uwm100 p
									inner join #ri_policies ri on ri.policy = p.policy
																  AND ri.rencnt = p.rencnt
                             WHERE  ISNULL(p.comdat, '') = ''
                                    AND p.poltyp = 'CSV'
									AND ISNULL(p.deleted_flag, 0) != 1
                             GROUP BY ri.policy + '_' + CAST(ri.rencnt AS VARCHAR(3))

                           ) B ON (A.PolicyCode = 'RI_TTY_' + B.Policycode)
        WHERE   A.SectionStartDate IS NULL
				AND A.source_key = @source_key;
*/
				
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


