-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_update_mpd_genius_staging


--  minute runtime...

CREATE PROCEDURE dbo.usp_update_mpd_genius_staging
AS /*****************************************************************************
	**		Name:	SSIS.usp_STG_Map_Policy_Direct_RI_Update
	**		Desc:	<Update RI and Map Direct Tables>
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		<01/22/2010> <Ferdinand GACER> 
	**		12/31/12	rmm				proc template, removed ALTER TABLE MPD
	**		01/30/13	tap				performance tune
	**		11/18/15	tap				remove updates to the att_plcy_edw table, as that table gets truncated and rebuilt later and these updates are applied then
  **    02/05/2021  Robert Mc Gonigle  This proc now updates EDW_PREPROD.dbo.MAP_POLICY_DIRECT rather than EDW_PREPROD.dbo.staging_MAP_POLICY_DIRECT_genius.
  **                                   Changed as part of the Genius EDW2 integration.
  **                                   It is called by EDW2 SSIS solution package edw2_load_mpd_mpri, task 'update level 4 load to mpd flag'.
  **                                   EDW2-337.
	******************************************************************************/

    SET NOCOUNT ON;
   -- SET ANSI_WARNINGS OFF 
	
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
 
			-- BEGIN FIXES FOR BAD DATA FROM GENIUS
			-- Risk Location Update PA as per Murzena for US Stat reporting June 23, 2008
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     RISK_LOC_ST = '28486306' ,
                RISK_LOC_ST_NAME = 'PENNSYLVANIA' ,
                RISK_LOC_ST_CD = 'PA'
        WHERE   PLCY_NBR IN ( 'U005820388/001' );


-- Risk Location Update LA as per Murzena for US Stat reporting June 23, 2008
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     RISK_LOC_ST = '28679048' ,
                RISK_LOC_ST_NAME = 'LOUISIANA' ,
                RISK_LOC_ST_CD = 'LA'
        WHERE   PLCY_NBR IN ( 'U004162302/001' );


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     RISK_LOC_ST = '28486281' ,
                RISK_LOC_ST_NAME = 'MICHIGAN' ,
                RISK_LOC_ST_CD = 'MI'
        WHERE   PLCY_NBR IN ( 'C000470/006', 'C000470/007' );


        DELETE  FROM EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        WHERE   policy_source = 'GENIUS'
		AND     PROD_CD IN ( 'AWRIP', 'AWRIX', 'AWRIXQ', 'AWRIPQ', 'RISUR',
                             'AWARP', 'AWARX' );


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     RISK_LOC_ST = '28606239' ,
                RISK_LOC_ST_NAME = 'CONNECTICUT' ,
                RISK_LOC_ST_CD = 'CT'
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
        WHERE   pol.PLCY_NBR IN ( 'C010246/001' -- ct
)
                AND RISK_LOC_ST <> '$NOOID';


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     RISK_LOC_ST = '28544716' ,
                RISK_LOC_ST_NAME = 'TEXAS' ,
                RISK_LOC_ST_CD = 'TX'
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
        WHERE   pol.PLCY_NBR IN ( 'C010258/001' -- tx
)
                AND RISK_LOC_ST <> '$NOOID';


-- assumed direct fix
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     ASSMD_DIRECT_NAME = 'Direct' ,
                ASSMD_DIRECT = '6829482' ,
                ASSMD_DIRECT_CD = 'D'
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
        WHERE   pol.PLCY_NBR IN ( 'P010802/001' );


-- EARNINGS FIXES
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     PLCY_STAT_CD = 'CL' ,
                PLCY_STAT_NAME = 'Booked' ,
                PLCY_STAT = '7057556' ,
                EXP__1 = '07/01/2009'
        WHERE   PLCY_NBR = 'C000470/007';


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     EXP__1 = '09/23/2013'
        WHERE   PLCY_NBR = 'C010323/001';


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     PLCY_STAT_CD = 'CL' ,
                PLCY_STAT_NAME = 'Booked' ,
                PLCY_STAT = '7057556' ,
                EXP__1 = '09/23/2013'
        WHERE   PLCY_NBR = 'ST00254/001';


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     EXP__1 = '09/16/2009'
        WHERE   PLCY_NBR = 'U001977795/001';


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     PLCY_STAT_CD = 'CL' ,
                PLCY_STAT_NAME = 'Booked' ,
                PLCY_STAT = '7057556' ,
                EXP__1 = '07/11/2013'
        WHERE   PLCY_NBR = 'U007183868/001';


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     PLCY_STAT_CD = 'CL' ,
                PLCY_STAT_NAME = 'Booked' ,
                PLCY_STAT = '7057556' ,
                EXP__1 = '05/15/2013'
        WHERE   PLCY_NBR = 'U007184545/001';


-- tom quinn 26 jan 2009
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     RISK_LOC_ST = '28447234' ,
                RISK_LOC_ST_NAME = 'CALIFORNIA' ,
                RISK_LOC_ST_CD = 'CA'
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT pol
        WHERE   pol.PLCY_NBR IN ( 'C008743/002' -- ct
)
                AND RISK_LOC_ST <> '$NOOID';


-- broker group
		UPDATE  mpr
        SET     
                HIGHLVL_BRKRGRP = mb.RBGCode ,
                HIGHLVL_BRKRGRP_NAME = mb.BrokerGroupRegion ,
                HIGHLVL_BRKRGRP_CD = mb.RBGCode ,
                BRKRGRP = mb.BGCode ,
                BRKRGRP_NAME = mb.MasterBrokerGroup ,
                BRKRGRP_CD = mb.BGCode

        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpr
                INNER JOIN EDW_STAGING.dbo.MAP_BROKER_GROUPS mb ON mb.BrokerCode = mpr.BRKR_CD COLLATE database_default
		WHERE	mpr.policy_source = 'GENIUS'
		AND		(
		ISNULL(HIGHLVL_BRKRGRP,'') <> ISNULL(mb.RBGCode,'') COLLATE database_default OR
		ISNULL(HIGHLVL_BRKRGRP_NAME,'') <> ISNULL(mb.BrokerGroupRegion,'') COLLATE database_default OR
		ISNULL(HIGHLVL_BRKRGRP_CD,'') <> ISNULL(mb.RBGCode,'') COLLATE DATABASE_DEFAULT OR
		ISNULL(BRKRGRP,'') <> ISNULL(mb.BGCode,'') COLLATE database_default OR
		ISNULL(BRKRGRP_NAME,'') <> ISNULL(mb.MasterBrokerGroup,'') COLLATE database_default OR
		ISNULL(BRKRGRP_CD,'') <> ISNULL(mb.BGCode,'') COLLATE database_default
		)

-- update broker states

        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     BRKR_ST = UPPER(st.[State Name])
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT map
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_STAT_ADMITTED_STATES st ON st.[Genius State Code] = map.BRKR_ADDR_LN_4
        WHERE   policy_source = 'GENIUS'
		        AND BRKR_ST = 'Uncoded'
                AND BRCH_GRP_NAME = 'USA'
                AND LEN(BRKR_ADDR_LN_4) = 2;


-- update dept to be P1LX where dept = P1 and LOB = P1LX
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     PLCY_PROD_DEPT = '31154459' ,
                PLCY_PROD_DEPT_NAME = 'Lexington MGA' ,
                PLCY_PROD_DEPT_CD = 'P1LX'
        WHERE   policy_source = 'GENIUS'
		        AND PLCY_PROD_DEPT_CD = 'P1'
                AND PLCY_LOB_CD = 'P1LX';


-- 6 pols fix
        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'tmp_6polsfixlob' )
            DROP TABLE [EDW_Staging].[dbo].tmp_6polsfixlob;

        SELECT  MAPORF AS PolicyNumber ,
                MAMANU + MAMASE AS Policycode ,
                LTRIM(RTRIM(SFC1CD)) AS DeptCode ,
                LTRIM(RTRIM(C1C1DS)) AS DeptName ,
                LTRIM(RTRIM(SFC2CD)) AS LOBCode ,
                LTRIM(RTRIM(C2C2DS)) AS LOBName
        INTO    [EDW_Staging].[dbo].tmp_6polsfixlob
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master zuma
                INNER JOIN SRC_GENIUS_DB.dbo.ZUSFDF00_SectionDetail zusf ON zuma.MAMANU = SFMANU
                                                              AND zuma.MAMASE = zusf.SFMASE
                INNER JOIN SRC_GENIUS_DB.dbo.ZHC1DF00_Class1 c1 ON c1.C1C1CD = SFC1CD
                INNER JOIN SRC_GENIUS_DB.dbo.ZHC2DF00_Class2 c2 ON c2.C2C2CD = SFC2CD
        WHERE   MAPORF IN ( 'C011804/001', 'P005826/004', 'P002887/006',
                            'P004303/005', 'C011802/001', 'C011803/001' );


        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     PLCY_PROD_DEPT = kaldept.BE_ID ,
                PLCY_PROD_DEPT_NAME = lob.DeptName ,
                PLCY_PROD_DEPT_CD = lob.DeptCode ,
                PLCY_LOB_NAME = lob.LOBName ,
                PLCY_LOB_CD = lob.LOBCode ,
                PLCY_LOB = kallob.BE_ID
        FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT map
                INNER JOIN [EDW_Staging].[dbo].tmp_6polsfixlob lob ON map.PLCY_NBR = lob.PolicyNumber COLLATE DATABASE_DEFAULT
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_LOB kallob ON lob.LOBCode = kallob.PLCY_LOB_CD COLLATE DATABASE_DEFAULT
                                                              AND kallob.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_PROD_DEPT kaldept ON lob.DeptCode = kaldept.PLCY_PROD_DEPT_CD COLLATE DATABASE_DEFAULT
                                                              AND kaldept.END_DATE = '12/31/9999'
        WHERE   map.PLCY_NBR IN ( 'C011804/001', 'P005826/004', 'P002887/006',
                                  'P004303/005', 'C011802/001', 'C011803/001' );

-- END FIXES FOR BAD DATA FROM GENIUS

						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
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

        SET @vs_user_message = 'Error: Loading destination_table_name between '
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


