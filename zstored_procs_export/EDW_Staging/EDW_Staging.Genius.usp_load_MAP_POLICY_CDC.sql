-- Database: EDW_Staging
-- Schema: Genius
-- Procedure: usp_load_MAP_POLICY_CDC


CREATE PROCEDURE [Genius].[usp_load_MAP_POLICY_CDC]
AS

  /*****************************************************************************
            **   Name:  [genius].[usp_load_MAP_POLICY_CDC]
            **   Desc:     updates table
            **   Tables:   edw_staging.genius.MAP_POLICY_CDC
            **               
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **
            **	  04/21/2021  Jean Joseph           added a piece of code to make sure we loaded all recent changes
            **
            ** 
 ******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
                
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

		Declare @NumberOfdays int
		Set @NumberOfDays=(SELECT	control_value_int 
							FROM	EDW_PREPROD.EDW2.BUILD_CONTROL
							WHERE	control_name='edw2_genius_days_to_stage');
                                
        IF EXISTS ( SELECT  *
                      FROM    tempdb.dbo.sysobjects
                      WHERE   id = OBJECT_ID('tempdb.dbo.##MAP_POLICY_CDC_BASE_EDW') )
          DROP TABLE ##MAP_POLICY_CDC_BASE_EDW;

--TRUNCATE TABLE edw_staging.dbo.MAP_POLICY_CDC_BASE_EDW

        SELECT DISTINCT
                plcy_cd
        INTO ##MAP_POLICY_CDC_BASE_EDW
        --FROM    EDW_PREPROD.dbo.ATT_PLCY_EDW
        --WHERE   SUBSTRING(plcy_cd, 1, 1) <> 'D'
        from edw_preprod.cognos.ATT_PLCY
        WHERE source_key = 2 AND end_date = '9999-12-31 00:00:00.000'



        IF EXISTS ( SELECT  *
                      FROM    tempdb.dbo.sysobjects
                      WHERE   id = OBJECT_ID('tempdb.dbo.##MAP_POLICY_CDC_BASE_GNS') )
          DROP TABLE ##MAP_POLICY_CDC_BASE_GNS;

        SELECT DISTINCT
                mamanu + mamase as plcy_cd
        INTO ##MAP_POLICY_CDC_BASE_GNS
        FROM    src_genius_db.dbo.zumadf00_master ZUMA
        JOIN SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME
        ON ZUMA.MAMANU = ZUME.MEMANU 
				AND ZUMA.MAMASE = ZUME.MEMASE 
        WHERE ZUME.MEMAIO = 1 -- InwardOutwardCode - 1 is direct - we don't want RI records


        IF EXISTS ( SELECT  *
                      FROM    tempdb.dbo.sysobjects
                      WHERE   id = OBJECT_ID('tempdb.dbo.##MAP_POLICY_CDC_BASE_MISSING') )
          DROP TABLE ##MAP_POLICY_CDC_BASE_MISSING;

-- new zuma records that are not in edw_preprod and not in GENZUMACHG?
        SELECT  MaMANU as memanu
                ,
                MaMASE as memase
                ,
                mamaeo as meedno
                ,
                CASE WHEN RTRIM(MaMATI) = '' THEN 'Uncoded'
                     ELSE MaMATI
                END AS MeMATI
                ,
                MaPORF as meporf 
        INTO ##MAP_POLICY_CDC_BASE_MISSING
        FROM    ##MAP_POLICY_CDC_BASE_GNS g
                LEFT OUTER JOIN ##MAP_POLICY_CDC_BASE_EDW e ON e.plcy_cd = g.plcy_cd COLLATE database_default
                INNER JOIN src_genius_db.dbo.zumadf00_master zuma ON g.plcy_cd = zuma.mamanu
                                                              + zuma.mamase
        WHERE   e.plcy_cd IS NULL
                AND e.plcy_cd COLLATE database_default NOT IN (
                SELECT  CDC.mamanu + cdc.mamase
                FROM    src_genius_db.dbo.GENZUMACHG CDC
                                WHERE   CDC.COLLECTIONDATE >= (DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0)));

-- detect missing
-- new zuma records that are not in edw_preprod - is this an extra check to get round the unreliability of GENZUMACHG?
                WITH    missing2
                          AS ( SELECT DISTINCT
                                        ZUMA.MAMANU + ZUMA.MAMASE COLLATE DATABASE_DEFAULT PLCY_CD
                               FROM     SRC_GENIUS_DB.dbo.ZUMADF00_Master ZUMA
                               JOIN SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME
                               ON ZUMA.MAMANU = ZUME.MEMANU 
			       AND ZUMA.MAMASE = ZUME.MEMASE 
                               WHERE ZUME.MEMAIO = 1 -- InwardOutwardCode - 1 is direct - we don't want RI records
                               EXCEPT
                               SELECT DISTINCT PLCY_CD
                               from edw_preprod.cognos.ATT_PLCY
                               WHERE source_key = 2 AND end_date = '9999-12-31 00:00:00.000'
                             )
                    INSERT  INTO ##MAP_POLICY_CDC_BASE_MISSING
                            ( [memanu] ,
                              [memase] ,
                              [meedno] ,
                              [MeMATI] ,
                              [meporf]
                            )
                            SELECT  MAMANU ,
                                    MAMASE ,
                                    MAMAEO ,
                                    CASE WHEN RTRIM(MAMATI) = ''
                                         THEN 'Uncoded'
                                         ELSE MAMATI
                                    END ,
                                    MAPORF
                            FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master
                                    INNER JOIN missing2 ON MAMANU + MAMASE = PLCY_CD
                                                           AND MAMANU + MAMASE NOT IN (
                                                           SELECT
                                                              memanu + memase
                                                           FROM
                                                              ##MAP_POLICY_CDC_BASE_MISSING );

BEGIN TRANSACTION 

TRUNCATE TABLE edw_staging.genius.MAP_POLICY_CDC

INSERT  INTO [EDW_Staging].genius.[MAP_POLICY_CDC]
        ( [MEMANU] ,
          [MEMASE] ,
          [MEEDNO] ,
          [MEMATI] ,
          [MEPORF]
        )
        SELECT DISTINCT
                MEMANU ,
                MEMASE ,
                MEEDNO ,
                CASE WHEN RTRIM(MEMATI) = '' THEN 'Uncoded'
                     ELSE MEMATI
                END --AS MEMATI
                ,
                MEPORF
        FROM    src_genius_db.dbo.ZUMEDF00_MasterEndorsement ZUME
                INNER JOIN src_genius_db.dbo.GENZUMACHG CDC ON CDC.mamanu = zume.memanu
                                                              AND cdc.mamase = zume.memase
        WHERE   cdc.collectiondate >= (DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0))

--SELECT * FROM src_genius_db.dbo.GENZUMACHG

INSERT  INTO [EDW_Staging].genius.[MAP_POLICY_CDC]
        ( [MEMANU] ,
          [MEMASE] ,
          [MEEDNO] ,
          [MEMATI] ,
          [MEPORF]
        )
        SELECT DISTINCT
                MEMANU ,
                MEMASE ,
                MEEDNO ,
                CASE WHEN RTRIM(MEMATI) = '' THEN 'Uncoded'
                     ELSE MEMATI
                END --AS MEMATI
                ,
                MEPORF
        FROM    src_genius_db.dbo.ZUMEDF00_MasterEndorsement ZUME
                INNER JOIN (	select 
								left (ltrim(rtrim(e9edfk)),6) as MAMANU,
								RIGHT (ltrim(rtrim(e9edfk)),3) as MAMASE, 
								edw_staging.dbo.udfOconv(E9EDDT) as COLLECTIONDATE
								from SRC_GENIUS_DB.dbo.ZWE9DF00
								where E9EDFN = 'POLICY'
								) CDC 
								
				ON CDC.mamanu = zume.memanu
                AND cdc.mamase = zume.memase
				WHERE   cdc.collectiondate >= (DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfDays,GETDATE())), 0))
                and cdc.MAMANU+cdc.MAMASE not in (select MEMANU+MEMASE from [EDW_Staging].genius.[MAP_POLICY_CDC])
                                     

INSERT  INTO [EDW_Staging].genius.[MAP_POLICY_CDC]
        ( [MEMANU] ,
          [MEMASE] ,
          [MEEDNO] ,
          [MEMATI] ,
          [MEPORF]
        )
        SELECT DISTINCT
                [memanu] ,
                [memase] ,
                [meedno] ,
                [MeMATI] ,
                [meporf]
        FROM    ##MAP_POLICY_CDC_BASE_MISSING cdc
        WHERE cdc.MEMANU+cdc.MEMASE not in (select MEMANU+MEMASE from [EDW_Staging].genius.[MAP_POLICY_CDC])

                                                                                                
-- Insert AWW policies into staging table so the AWW update procs will update correctly

		select distinct rtrim(PolicyNumber) as PolicyNumber
		into #aww
		from EDW_Staging.dbo.STG_CBE_AWW
		where source = 'GENIUS'
INSERT  INTO [EDW_Staging].genius.[MAP_POLICY_CDC]
        ( [MEMANU] ,
          [MEMASE] ,
          [MEEDNO] ,
          [MEMATI] ,
          [MEPORF]
        )
        SELECT  ZUMA.MaMANU as memanu,
                ZUMA.MaMASE as memase,
                ZUMA.mamaeo as meedno,
                CASE WHEN RTRIM(ZUMA.MaMATI) = '' THEN 'Uncoded' ELSE ZUMA.MaMATI END AS MeMATI,
                ZUMA.MaPORF as meporf 
        FROM    src_genius_db.dbo.zumadf00_master ZUMA
		WHERE   ZUMA.MaPORF in (select PolicyNumber from #aww)
        AND     ZUMA.MaMANU+ZUMA.MaMASE not in (select MEMANU+MEMASE from [EDW_Staging].genius.[MAP_POLICY_CDC])
		
-- Add records we want to restage. We might want to do this to refresh some policies or their lower level entities (section, section detail etc.)
-- Having a dedicated table for this means we can restage data using a data patch rather than manipulating code.

        IF EXISTS ( SELECT  *
                      FROM    tempdb.dbo.sysobjects
                      WHERE   id = OBJECT_ID('tempdb.dbo.#ReStage') )
          DROP TABLE #ReStage;

		select distinct rtrim(PolicyNumber) as PolicyNumber
		into #ReStage
		from EDW_Staging.genius.ReStagePolicy

INSERT  INTO [EDW_Staging].genius.[MAP_POLICY_CDC]
        ( [MEMANU] ,
          [MEMASE] ,
          [MEEDNO] ,
          [MEMATI] ,
          [MEPORF]
        )
        SELECT  ZUMA.MaMANU as memanu,
                ZUMA.MaMASE as memase,
                ZUMA.mamaeo as meedno,
                CASE WHEN RTRIM(ZUMA.MaMATI) = '' THEN 'Uncoded' ELSE ZUMA.MaMATI END AS MeMATI,
                ZUMA.MaPORF as meporf 
        FROM    src_genius_db.dbo.zumadf00_master ZUMA
		WHERE   ZUMA.MaPORF in (select PolicyNumber from #ReStage)
        AND     ZUMA.MaMANU+ZUMA.MaMASE not in (select MEMANU+MEMASE from [EDW_Staging].genius.[MAP_POLICY_CDC])

		--Added by Jean Joseph on 04/21/2021
		-- Make sure we loaded all recent changes
		INSERT  INTO [EDW_Staging].genius.[MAP_POLICY_CDC]
        ( [MEMANU] ,
          [MEMASE] ,
          [MEEDNO] ,
          [MEMATI] ,
          [MEPORF]
        )
        SELECT  ZUMA.MaMANU as memanu,
                ZUMA.MaMASE as memase,
                ZUMA.mamaeo as meedno,
                CASE WHEN RTRIM(ZUMA.MaMATI) = '' THEN 'Uncoded' ELSE ZUMA.MaMATI END AS MeMATI,
                ZUMA.MaPORF as meporf
        FROM    src_genius_db.dbo.zumadf00_master ZUMA
        JOIN SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME
        ON ZUMA.MAMANU = ZUME.MEMANU 
				AND ZUMA.MAMASE = ZUME.MEMASE
        WHERE   EDW_Staging.dbo.udfOconv(zuma.MADTLU) >= (DATEADD(dd, DATEDIFF(dd, 0, DATEADD(DAY,-@NumberOfdays,GETDATE())), 0))
		    AND   ZUMA.MaMANU+ZUMA.MaMASE NOT IN (SELECT MEMANU+MEMASE FROM [EDW_Staging].genius.[MAP_POLICY_CDC])
        AND ZUME.MEMAIO = 1 -- InwardOutwardCode - 1 is direct - we don't want RI records

    --we want to truncate ReStagePolicy after we have added the records to MAP_POLICY_CDC, so we don't repeatedly load the same policies
    TRUNCATE TABLE EDW_Staging.genius.ReStagePolicy

    --SELECT * FROM [EDW_Staging].genius.[MAP_POLICY_CDC] WHERE MEPORF IN ('C001367/001', 'C001625/001')

    SELECT @vn_rows_processed = COUNT(*) FROM [genius].MAP_POLICY_CDC
	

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
	

