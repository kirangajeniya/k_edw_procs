-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Map_Policy_Direct_Update


CREATE PROCEDURE SSIS.usp_DRW_Map_Policy_Direct_Update
AS /*****************************************************************************
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		5/8/12		rmm				added indexes / changed to proc template
	**		5/11/12		rmm				removed brkr code index on MPD
	**		11/27/12	rmm				modify att_cov_edw index
	**		1/10/13		rmm				removed idx_ATT_COV_EDW2
	**		1/30/13		tap				performance tune
	**		9/05/13		tq				broker groups for Map Policy RI
	**		4/18/14		tap				delete mpd broker groups update, now part of ssis mpd build package
	**		4/22/14		tap				move code from post build update to this proc for Procede outward bridge
	**		9/24/14		tap				Change prod dept to C6 for policy 0309-1722-P/1320745
	**		10/8/14		tap				Change prod group to CASUALTY for policy 0309-1722-P/1320745
	**		10/9/14		tq				Hartan Primary Construction Fix INC0173172 / CCB 4223
	**		11/21/14	tq				Change Renewal Indicator on Insteel Knight MedAssets and Allscripts
	**		12/29/14	tq				Change Renewal Indicator logic to be table driven EDW_PREPROD.dbo.LOOKUP_POLICIES_TO_FIX
	**		02/03/15	tq				Update primary excess flag for Genius policies
	**		02/05/15	tq				Update null sub products for Genius and OB
	**		11/19/15	tap				Update to make mpd delta for dragon policies
	**		12/20/16	tap				Update to utilize mpd partition policy_source column for query optimization
	**		04/12/17	tap				Performance tune
	**		04/14/17	tap				move genius updates to proc usp_DRW_Att_Plcy_Drw_Map_Policy_DRW
	**		01/08/18	MG				update assumed direct flag to assumed for 0310-4656/1834602
	******************************************************************************/

    SET NOCOUNT ON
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
        @vs_object_name VARCHAR(50)
	
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
-- broker group on Map Policy RI
	/************************************************************************************************
	Changes made by RI on 11/08/2017 - changed to update MAP_POLICY_DIRECT as well as MAP_POLICY_RI
	************************************************************************************************/
        UPDATE  mpr
        SET     HIGHLVL_BRKRGRP = mb.RBGCode ,
                HIGHLVL_BRKRGRP_NAME = mb.BrokerGroupRegion ,
                HIGHLVL_BRKRGRP_CD = mb.RBGCode ,
                BRKRGRP = mb.BGCode ,
                BRKRGRP_NAME = mb.MasterBrokerGroup ,
                BRKRGRP_CD = mb.BGCode
        FROM    EDW_PREPROD.dbo.MAP_POLICY_RI mpr
                INNER JOIN EDW_STAGING.dbo.MAP_BROKER_GROUPS mb ON mb.BrokerCode = mpr.BRKR_CD COLLATE database_default
		WHERE	mpr.be_id not like 'P%'
		AND		(
		ISNULL(HIGHLVL_BRKRGRP,'') <> ISNULL(mb.RBGCode,'') COLLATE database_default OR
		ISNULL(HIGHLVL_BRKRGRP_NAME,'') <> ISNULL(mb.BrokerGroupRegion,'') COLLATE database_default OR
		ISNULL(HIGHLVL_BRKRGRP_CD,'') <> ISNULL(mb.RBGCode,'') COLLATE DATABASE_DEFAULT OR
		ISNULL(BRKRGRP,'') <> ISNULL(mb.BGCode,'') COLLATE database_default OR
		ISNULL(BRKRGRP_NAME,'') <> ISNULL(mb.MasterBrokerGroup,'') COLLATE database_default OR
		ISNULL(BRKRGRP_CD,'') <> ISNULL(mb.BGCode,'') COLLATE database_default
		)

		UPDATE  mpr
        SET     
		HIGHLVL_BRKRGRP = mb.RBGCode ,
                HIGHLVL_BRKRGRP_NAME = mb.BrokerGroupRegion ,
                HIGHLVL_BRKRGRP_CD = mb.RBGCode ,
                BRKRGRP = mb.BGCode ,
                BRKRGRP_NAME = mb.MasterBrokerGroup ,
                BRKRGRP_CD = mb.BGCode

        FROM    EDW_PREPROD.dbo.[MAP_POLICY_DIRECT] mpr
                INNER JOIN EDW_STAGING.dbo.MAP_BROKER_GROUPS mb ON mb.BrokerCode = mpr.BRKR_CD COLLATE database_default
		WHERE	mpr.be_id not like 'P%'
		AND		(
		ISNULL(HIGHLVL_BRKRGRP,'') <> ISNULL(mb.RBGCode,'') COLLATE database_default OR
		ISNULL(HIGHLVL_BRKRGRP_NAME,'') <> ISNULL(mb.BrokerGroupRegion,'') COLLATE database_default OR
		ISNULL(HIGHLVL_BRKRGRP_CD,'') <> ISNULL(mb.RBGCode,'') COLLATE DATABASE_DEFAULT OR
		ISNULL(BRKRGRP,'') <> ISNULL(mb.BGCode,'') COLLATE database_default OR
		ISNULL(BRKRGRP_NAME,'') <> ISNULL(mb.MasterBrokerGroup,'') COLLATE database_default OR
		ISNULL(BRKRGRP_CD,'') <> ISNULL(mb.BGCode,'') COLLATE database_default
		)
		
        UPDATE  edw_preprod.dbo.att_plcy_edw
        SET     policy_subproduct = CASE WHEN ty.be_name IN (
                                              'Fac Proportional',
                                              'Reinsurance (Treaty)',
                                              'Reinsurance International',
                                              'Treaty RI' ) THEN 'Other'
                                         ELSE policy_subproduct
                                    END
        FROM    edw_preprod.dbo.att_plcy_edw att
                INNER JOIN edw_preprod.dbo.map_policy_direct map ON map.plcy = att.be_id
                INNER JOIN edw_preprod.dbo.ATT_PLCY_LOB lob ON lob.be_id = map.plcy_lob
                INNER JOIN edw_preprod.dbo.ATT_PLCY_TYPE ty ON ty.be_id = map.plcy_type
        WHERE   map.policy_source = 'DRAGON' and policy_subproduct IS NULL AND lob.BE_NAME <> 'Uncoded'

		-- Update SubProducts where null based upon mapping table
        UPDATE  att
        SET     policy_subproduct = lkp.POLICY_SUBPRODUCT
        FROM    edw_preprod.dbo.att_plcy_edw att
                INNER JOIN edw_preprod.dbo.map_policy_direct map ON map.plcy = att.be_id
                INNER JOIN edw_preprod.dbo.LOOKUP_SUBPRODUCT lkp ON lkp.LOB_CD = map.PLCY_LOB_CD
        WHERE   map.policy_source = 'DRAGON' and att.policy_subproduct IS NULL


-- ADD TICKER

        UPDATE  edw_preprod.dbo.map_policy_ri
        SET     ASSRD_TICKER = 'Uncoded'
		WHERE	be_id not like 'P%'


        UPDATE  edw_preprod.dbo.map_policy_direct
        SET     ASSRD_TICKER = tc.Ticker
        FROM    edw_preprod.dbo.map_policy_direct pol
                INNER JOIN EDW_STAGING.dbo.MAP_COMPANY_Ticker tc ON tc.companycode COLLATE database_default = pol.assrd_cd
        WHERE   pol.policy_source = 'DRAGON'


        UPDATE  edw_preprod.dbo.map_policy_ri
        SET     ASSRD_TICKER = tc.Ticker
        FROM    edw_preprod.dbo.map_policy_ri pol
                INNER JOIN EDW_STAGING.dbo.MAP_COMPANY_Ticker tc ON tc.companycode COLLATE database_default = pol.assrd_cd
		WHERE	pol.be_id not like 'P%'

	/*****************************
	Changes made by TQ on 12/10/2009
	*****************************/
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     RISK_LOC_ST_NAME = 'Puerto Rico' ,
                RISK_LOC_ST_CD = 'PRIC3' ,
                RISK_LOC_ST = '49334054' ,
                RISK_LOC_ST_PARENT = '49334054'
        WHERE   plcy_nbr LIKE '0304-6181%'

	-- WO51101 set prod dept code to be C21 
	-- rather than PL PRIVNFP for D&O Private/Not for Profit
        UPDATE  edw_preprod.dbo.map_policy_direct
        SET     masterclass1_cd = 'C21' ,
                PLCY_PROD_DEPT_CD = 'C21'
        WHERE   POLICY_SOURCE = 'DRAGON' and PLCY_PROD_DEPT_CD = 'PL PRIVNFP'

	-- set All DBA to misc/foreign
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     RISK_LOC_ST = '29595864' ,
                RISK_LOC_ST_CD = 'MISC' ,
                RISK_LOC_ST_NAME = 'Misc/Incidental Foreign'
        WHERE   POLICY_SOURCE = 'DRAGON' and PLCY_LOB_CD = 'DEFENSEBASEACT'

	-- 3) Dragon Pols > Code Risk Loc State to misc/incidental/foreign
	-- should be redundant
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     RISK_LOC_ST = '29595864' ,
                RISK_LOC_ST_CD = 'MISC' ,
                RISK_LOC_ST_NAME = 'Misc/Incidental Foreign'
        WHERE   PLCY_NBR IN ( '0304-9851/382143', '0305-1302/384328',
                              '0305-1339/381237', '0305-1962/393975',
                              '0305-0720/382123', '0305-0345/382108',
                              '0305-0344/382115' )

	-- murzena leung stat issues
	-- tq 25-apr-2011
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     RISK_LOC_ST_PARENT = '29595864' ,
                RISK_LOC_ST_CD = 'MISC' ,
                RISK_LOC_ST = '29595864' ,
                RISK_LOC_ST_NAME = 'Misc/Incidental Foreign'
        WHERE   PLCY_NBR IN ( '8000-0124/466861', '0305-2881/414452',
                              '0305-4819/428106', '0305-4819/443519',
                              '0305-6890/466646', '0306-1165/542744',
                              '0306-1705/532578', '8000-0008/444725',
                              '8000-0013/444809', '8000-0024/444671',
                              '8000-0030/445182', '8000-0031/444746',
                              '8000-0045/444624', '8000-0051/444806',
                              '8000-0059/444675', '8000-0081/448153',
                              '8000-0088/457898', '8000-0099/454157',
                              '8000-0113/470749', '8000-0149/472375',
                              '8000-0152/474099', '8000-0173/480136',
                              '8000-0238/504929', '8000-0238/571338',
                              '8000-0254/511171', '8000-0256/511193',
                              '8000-0279/519599', '8000-0288/527525',
                              '8000-0307/531445', '8000-0419/578109' )

        UPDATE  mpd
        SET     RISK_LOC_ST = xx.BE_ID ,
                RISK_LOC_ST_CD = xx.RISK_LOC_ST_CD ,
                RISK_LOC_ST_NAME = xx.BE_NAME
        FROM    EDW_PREPROD.dbo.map_policy_direct mpd
                INNER JOIN ( SELECT TOP 1
                                    BE_ID ,
                                    BE_NAME ,
                                    RISK_LOC_ST_CD
                             FROM   EDW_PREPROD.dbo.ATT_RISK_LOC_ST
                             WHERE  END_DATE = '12/31/9999'
                                    AND RISK_LOC_ST_CD = 'NY'
                           ) xx ON 1 = 1
        WHERE   mpd.PLCY_NBR = '0305-4232/407210'
                AND RISK_LOC_ST_NAME = 'WYOMING'

        UPDATE  mpd
        SET     RISK_LOC_ST = xx.BE_ID ,
                RISK_LOC_ST_CD = xx.RISK_LOC_ST_CD ,
                RISK_LOC_ST_NAME = xx.BE_NAME
        FROM    EDW_PREPROD.dbo.map_policy_direct mpd
                INNER JOIN ( SELECT TOP 1
                                    BE_ID ,
                                    BE_NAME ,
                                    RISK_LOC_ST_CD
                             FROM   EDW_PREPROD.dbo.ATT_RISK_LOC_ST
                             WHERE  END_DATE = '12/31/9999'
                                    AND RISK_LOC_ST_CD = 'FL'
                           ) xx ON 1 = 1
        WHERE   mpd.PLCY_NBR = '5120-0067/1052428'
                AND RISK_LOC_ST_NAME = 'COLORADO'

        UPDATE  mpd
        SET     RISK_LOC_ST = xx.BE_ID ,
                RISK_LOC_ST_CD = xx.RISK_LOC_ST_CD ,
                RISK_LOC_ST_NAME = xx.BE_NAME
        FROM    EDW_PREPROD.dbo.map_policy_direct mpd
                INNER JOIN ( SELECT TOP 1
                                    BE_ID ,
                                    BE_NAME ,
                                    RISK_LOC_ST_CD
                             FROM   EDW_PREPROD.dbo.ATT_RISK_LOC_ST
                             WHERE  END_DATE = '12/31/9999'
                                    AND RISK_LOC_ST_CD = 'FL'
                           ) xx ON 1 = 1
        WHERE   mpd.PLCY_NBR = '5122-0067/1052429'
                AND RISK_LOC_ST_NAME = 'COLORADO'

        UPDATE  mpd
        SET     RISK_LOC_ST = xx.BE_ID ,
                RISK_LOC_ST_CD = xx.RISK_LOC_ST_CD ,
                RISK_LOC_ST_NAME = xx.BE_NAME
        FROM    EDW_PREPROD.dbo.map_policy_direct mpd
                INNER JOIN ( SELECT TOP 1
                                    BE_ID ,
                                    BE_NAME ,
                                    RISK_LOC_ST_CD
                             FROM   EDW_PREPROD.dbo.ATT_RISK_LOC_ST
                             WHERE  END_DATE = '12/31/9999'
                                    AND RISK_LOC_ST_CD = 'MA'
                           ) xx ON 1 = 1
        WHERE   mpd.PLCY_NBR = '5122-0093/1126555'
                AND RISK_LOC_ST_NAME = 'MAINE'

	-- 2014-09-26 changes as per Andrew Starr - tp ME CCB 4130
        UPDATE  edw_preprod.dbo.map_policy_direct
        SET     PROD_DEPT = '112135916' ,
                PROD_DEPT_NAME = 'Environmental' ,
                PROD_DEPT_CD = 'C6' ,
                PROD_GRP = '7085468' ,
                PROD_GRP_NAME = 'CASUALTY' ,
                PROD_GRP_CD = 'CAS' ,
                PLCY_PROD_DEPT = '112135326' ,
                PLCY_PROD_DEPT_NAME = 'Environmental' ,
                PLCY_PROD_DEPT_CD = 'C6' ,
                PLCY_PROD_GRP = '7056618' ,
                PLCY_PROD_GRP_NAME = 'CASUALTY' ,
                PLCY_PROD_GRP_CD = 'CAS'
        WHERE   plcy_nbr = '0309-1722-P/1320745'

    -- Hartan Primary Construction Fix INC0173172 / CCB 4223
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     PLCY_PROD_DEPT_CD = 'C5' ,
                PLCY_PROD_DEPT_NAME = 'Program Business' ,
                PLCY_PROD_DEPT = '29486064'
        WHERE   1 = 1
                AND PLCY_PROD_DEPT_CD = 'CPC'
                AND UW_LAST_NM IN ( 'Panchal', 'Pianowski' )
                AND PLCY_REC_TYPE_CD = '2'
                AND BRKR_NAME LIKE 'hartan brokerage%' 
                AND POLICY_SOURCE = 'DRAGON'

	-- Change Renewal Indicator on Insteel Knight MedAssets and Allscripts
	
        UPDATE  EDW_PREPROD.dbo.MAP_POLICY_DIRECT
        SET     RENEW_BUS_NAME = 'Renewal' ,
                RENEW_BUS_CD = 'Y' ,
                RENEW_BUS = '25701484'
        WHERE   PLCY_NBR IN ( SELECT DISTINCT
                                        PLCY_NBR
                              FROM      EDW_PREPROD.dbo.LOOKUP_POLICIES_TO_FIX
                              WHERE     REASON_CD = 'CHGTORENEWAL' )

		-- update assumed direct flag to assumed for 0310-4656/1834602
		UPDATE EDW_PREPROD..MAP_POLICY_DIRECT SET ASSMD_DIRECT ='6829478', ASSMD_DIRECT_NAME='Assumed', ASSMD_DIRECT_CD='A'    WHERE PLCY_NBR='0310-4656/1834602'
		AND ASSMD_DIRECT_CD <>'A'


		/*Gather info for etl_controller*/

			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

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
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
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

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

