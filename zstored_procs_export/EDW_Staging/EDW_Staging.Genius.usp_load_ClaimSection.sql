-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_ClaimSection


CREATE   PROCEDURE  [Genius].[usp_load_ClaimSection]
AS

/*************************************************************************************************
**		Date:		Author:					Description:
**		----------	------------	---------------------------------------
**		04/03/2020	CDA				Load Genius.ClaimSection
**								
**************************************************************************************************/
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
        WHERE   source_name = 'Genius';

		--TRUNCATE TABLE Genius.HASH_ClaimAuthEntries
		TRUNCATE TABLE Genius.ClaimSection

            IF EXISTS ( SELECT  *
                        FROM    tempdb.dbo.sysobjects
                        WHERE   id = OBJECT_ID('tempdb.dbo.##SetOfMissingClaimSections') )
                DROP TABLE ##SetOfMissingClaimSections;
SELECT DISTINCT 	
				ZKFB.FBFANO, 
				ZKFB.FBFBTL, 
				ZKFB.FBFB1M, 
				ZKFB.FBFB2M, 
				ZKFB.FBFB3M, 
				ZKFB.FBFBLT, 
				ZKFB.FBFBPG, 
				ZKFB.FBFBPT, 
				ZKFB.FBFBCD, 
				ZKFB.FBFBMN, 
				ZKFB.FBFBMS, 
				ZKFB.FBFBSS, 
				ZKFB.FBFBSD, 
				ZKFB.FBFBCV
      INTO ##SetOfMissingClaimSections
			FROM         SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB
			INNER JOIN
								  SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA ON ZKFB.FBFANO = ZKFA.FAFANO
		CREATE TABLE #HASH_ClaimAuthEntries (
			[T7FANO] [numeric](9, 0) NULL,
			[T7FBCD] [numeric](3, 0) NULL,
			[T7T8ID] [varchar](10) NULL			
		)

		INSERT INTO #HASH_ClaimAuthEntries (
			[T7FANO],
			[T7FBCD],
			[T7T8ID]
		) 
			select 
			distinct s2.T7FANO,s2.T7FBCD,max(s2.T7T8ID)
			from 
			(
			Select distinct
				FBFANO, 
				FBFBTL, 
				FBFB1M, 
				FBFB2M, 
				FBFB3M, 
				FBFBLT, 
				FBFBPG, 
				FBFBPT, 
				FBFBCD, 
				FBFBMN, 
				FBFBMS, 
				FBFBSS, 
				FBFBSD, 
				FBFBCV
			from
			(
			SELECT DISTINCT 	
				ZKFB.FBFANO, 
				ZKFB.FBFBTL, 
				ZKFB.FBFB1M, 
				ZKFB.FBFB2M, 
				ZKFB.FBFB3M, 
				ZKFB.FBFBLT, 
				ZKFB.FBFBPG, 
				ZKFB.FBFBPT, 
				ZKFB.FBFBCD, 
				ZKFB.FBFBMN, 
				ZKFB.FBFBMS, 
				ZKFB.FBFBSS, 
				ZKFB.FBFBSD, 
				ZKFB.FBFBCV
			FROM         SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB
			INNER JOIN
								  SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA ON ZKFB.FBFANO = ZKFA.FAFANO
			where ZKFB.FBFANO in (select FAFANO from EDW_Staging.Genius.MAP_Claims_CDC)
      
			UNION ALL

SELECT DISTINCT 	
				src.FBFANO, 
				src.FBFBTL, 
				src.FBFB1M, 
				src.FBFB2M, 
				src.FBFB3M, 
				src.FBFBLT, 
				src.FBFBPG, 
				src.FBFBPT, 
				src.FBFBCD, 
				src.FBFBMN, 
				src.FBFBMS, 
				src.FBFBSS, 
				src.FBFBSD, 
				src.FBFBCV
FROM ##SetOfMissingClaimSections src
LEFT JOIN (select distinct clm_sect_cd
      --from edw_preprod.dbo.att_clm_sect
      from edw_preprod.cognos.att_clm_sect
      WHERE source_key = 2 AND end_date = '9999-12-31 00:00:00.000'
      ) edw
ON rtrim(convert(varchar(9),src.FBFANO)+convert(varchar(3),src.FBFBCD)) = edw.clm_sect_cd
WHERE edw.clm_sect_cd IS NULL
			) T1)s1

			inner  join (
				SELECT distinct
				T7FANO, T7FBCD, T7T8ID
				FROM SRC_GENIUS_DB.dbo.ZKT7DF00_ClaimAuthEntries A 
				where  T7TAPU = ( select max(T7TAPU) from SRC_GENIUS_DB.dbo.ZKT7DF00_ClaimAuthEntries Z where Z.T7FANO = A.T7FANO and Z.T7FBCD = A.T7FBCD)
			)s2
			on s1.FBFANO=s2.T7FANO and s1.FBFBCD=s2.T7FBCD
			group by s2.T7FANO,s2.T7FBCD


        INSERT INTO Genius.ClaimSection (
			[CLM_CD]
			,[SECT_CD]
			,[SECT_NAME]
			,[UALN_TYP]
			,[PART_GRP_NUM]
			,[MJR_PART_TYP_CD]
			,[MJR_PART_TYP]
			,[MVMT1_TYP1_LST_MVD_CD]
			,[MVMT2_TYP1_LST_MVD_CD]
			,[MVMT3_TYP1_LST_MVD_CD]
			,[AUTH_BY_CD]
			,source_key
		) 
			select --distinct			
			s1.CLM_CD, 
			s1.SECT_CD,
			s1.SECT_NAME,
			TRIM(s1.FBFBLT) AS UALN_TYP,
			CAST(s1.FBFBPG AS char(50)) AS part_grp_num,
			s1.MJR_PART_TYP_CD, 
			s1.MJR_PART_TYP,
			s1.MVMT1_TYP1_LST_MVD_CD, 
			s1.MVMT2_TYP1_LST_MVD_CD, 
			s1.MVMT3_TYP1_LST_MVD_CD, 	
			CASE WHEN LEN(TRIM(T7T8ID)) = 0 OR s2.T7T8ID IS NULL THEN '-9999' ELSE TRIM(s2.T7T8ID) END AS AUTH_BY_CD,
			@source_key
			FROM 
			(Select distinct
				FBFANO, EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FBFANO,'-9999') as CLM_CD, 
				EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim((convert(varchar,FBFANO) + convert (varchar ,FBFBCD)),'-9999') as SECT_CD,
				EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FBFBTL,'Uncoded')  as SECT_NAME, EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FBFB1M,'-9999') as MVMT1_TYP1_LST_MVD_CD, 
				EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FBFB2M,'-9999') as MVMT2_TYP1_LST_MVD_CD, EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim( FBFB3M,'-9999') as MVMT3_TYP1_LST_MVD_CD, 
				FBFBLT, FBFBPG, EDW_Staging.dbo.udfReplaceNullsSpacesAndTrim(FBFBPT,'-9999') as MJR_PART_TYP_CD, 
				EDW_Staging.dbo.udfStringDecode(LTRIM(RTRIM(FBFBPT)),'|1=Inward|2=reinsurance|3=cust_group|4=RI|') as MJR_PART_TYP,	FBFBCD, FBFBMN, FBFBMS, FBFBSS, FBFBSD, FBFBCV
			from
			(
			SELECT DISTINCT ZKFB.FBFANO, ZKFB.FBFBTL, ZKFB.FBFB1M, ZKFB.FBFB2M, ZKFB.FBFB3M, ZKFB.FBFBLT, ZKFB.FBFBPG, ZKFB.FBFBPT, ZKFB.FBFBCD, ZKFB.FBFBMN, ZKFB.FBFBMS, ZKFB.FBFBSS, 
					ZKFB.FBFBSD, ZKFB.FBFBCV
			FROM         SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection ZKFB
			INNER JOIN
									SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster ZKFA ON ZKFB.FBFANO = ZKFA.FAFANO
			where ZKFB.FBFANO in (select FAFANO from EDW_Staging.Genius.MAP_Claims_CDC)

			UNION ALL

			SELECT DISTINCT 	
				src.FBFANO, 
				src.FBFBTL, 
				src.FBFB1M, 
				src.FBFB2M, 
				src.FBFB3M, 
				src.FBFBLT, 
				src.FBFBPG, 
				src.FBFBPT, 
				src.FBFBCD, 
				src.FBFBMN, 
				src.FBFBMS, 
				src.FBFBSS, 
				src.FBFBSD, 
				src.FBFBCV
FROM ##SetOfMissingClaimSections src
LEFT JOIN (select distinct clm_sect_cd
      from edw_preprod.cognos.att_clm_sect
      WHERE source_key = 2 AND end_date = '9999-12-31 00:00:00.000'
      ) edw
ON rtrim(convert(varchar(9),src.FBFANO)+convert(varchar(3),src.FBFBCD)) = edw.clm_sect_cd
WHERE edw.clm_sect_cd IS NULL
			) T1)s1
			Left Outer Join  (SELECT T7FANO, T7FBCD,T7T8ID FROM #HASH_ClaimAuthEntries)s2
			on s1.FBFANO=s2.T7FANO and s1.FBFBCD=s2.T7FBCD

      /*
			INSERT INTO Genius.ClaimSection (
				[CLM_CD]
				,[SECT_CD]
				,[SECT_NAME]
				,[UALN_TYP]
				,[PART_GRP_NUM]
				,[MJR_PART_TYP_CD]
				,[MJR_PART_TYP]
				,[MVMT1_TYP1_LST_MVD_CD]
				,[MVMT2_TYP1_LST_MVD_CD]
				,[MVMT3_TYP1_LST_MVD_CD]
				,[AUTH_BY_CD]
        ,source_key
			) 
			VALUES (
				'-9999','-9999','Uncoded','Uncoded','-9999','-9999','Uncoded','-9999','-9999','-9999','-9999', @source_key
			)
      */
------------------------------------------------------------------------------------
--Updates from usp_PostETLDataCleanup_Claim
	-- add dummy claim sections for those claims which are missing them
		INSERT INTO edw_staging.Genius.ClaimSection
							  (CLM_CD
							  , SECT_CD
							  , SECT_NAME
							  , UALN_TYP
							  , PART_GRP_NUM
							  , MJR_PART_TYP_CD
							  , MJR_PART_TYP
							  , MVMT1_TYP1_LST_MVD_CD
							  , MVMT2_TYP1_LST_MVD_CD
							  , MVMT3_TYP1_LST_MVD_CD
							  , AUTH_BY_CD
                , source_key)

						SELECT     Claim.CLM_CD
								, Claim.CLM_CD + '100000' AS SECT_CD
								, 'Uncoded' AS SECT_NAME
								, 'Uncoded' AS UALN_TYP
								, 'Uncoded' AS PART_GRP_NUM
								,  - 9999 AS MJR_PART_TYP_CD
								, 'Uncoded' AS MJR_PART_TYP
								, - 9999 AS MVMT1_TYP1_LST_MVD_CD
								, - 9999 AS MVMT2_TYP1_LST_MVD_CD
								, - 9999 AS MVMT3_TYP1_LST_MVD_CD
								, - 9999 AS AUTH_BY_CD
                , @source_key
						FROM         edw_staging.Genius.ClaimSection ClaimSection 
								RIGHT OUTER JOIN edw_staging.Genius.Claim Claim 
									ON ClaimSection.CLM_CD = Claim.CLM_CD
						WHERE     (ClaimSection.CLM_CD IS NULL)
--End updates from usp_PostETLDataCleanup_Claim

------------------------------------------------------------------------------------
		
		SELECT @vn_rows_processed = COUNT(*) FROM [EDW_Staging].Genius.ClaimSection
	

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
	


