-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Map_Policy_Zume


CREATE PROCEDURE [SSIS].[usp_STG_Map_Policy_Zume]
AS 

	/*****************************************************************************
		* Purpose:	Conversion SP for d:\ETL_Staging_Scripts\MAP_POLICY_ZUME.sql

		
			07/24/2009 rmotiani		version 1
			12/27/12	rmm			proc template
			4/30/16		tq			revised memac1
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		


TRUNCATE TABLE EDW_STAGING.dbo.MAP_POLICY_ZUME

 
CREATE TABLE #MAP_Policy_EndorsementStatusTMP
    (
      [MEMANU] CHAR(6)
    , [MEMASE] CHAR(3)
    , [MEEDNO] CHAR(3)
    ,         

		-- Endorsement Value Add fields
      [MEEDNO_POLICY] CHAR(3)
    , -- Policy Endorsement #
      [MEELST] DECIMAL(7 , 0)
    , -- Endorsement Start date
      [MEELED] DECIMAL(7 , 0)
    , -- Endorsement End Date
      [MEETCD] CHAR(3)
    , -- Endorsement Type
      [MEELAN] CHAR(8)
    , -- Endorsement Authorised By User
      [MEDTSE] DECIMAL(7 , 0)
    , -- Endorsement Authorised Date
      [MEELMS] CHAR(1)
    , -- Policy Endorsement Status
      [NATIVE] CHAR(1)
    , -- Native record flag = "N" for 'created' records.
		-- Endorsement Value Add fields
      [MEMATI] CHAR(30)
    , [MEMADS] DECIMAL(7 , 0)
    , [MEMADE] DECIMAL(7 , 0)
    , [MEMAMT] CHAR(1)
    , [MESSCD] CHAR(2)
    , [MEPRCO] CHAR(6)
    , [MEKPSQ] CHAR(3)
    , [MEMAI1] CHAR(1)
    , [MEMAI2] CHAR(1)
    , [MENRGU] DECIMAL(9 , 0)
    , [MEICDT] DECIMAL(7 , 0)
    , [MEUWYR] DECIMAL(3 , 0)
    , [MEOGIC] DECIMAL(7 , 0)
    , [MEEKDT] DECIMAL(7 , 0)
    , [MEMAWD] DECIMAL(7 , 0)
    , [MEINTM] DECIMAL(6 , 0)
    , [MEEXTM] DECIMAL(6 , 0)
    , [MEPORF] CHAR(15)
    , [MEMASN] CHAR(12)
    , [MEMJCD] CHAR(3)
    , [MEMNCD] CHAR(3)
    , [MEMAIT] CHAR(1)
    , [MEPNSN] CHAR(8)
    , [MEBRNC] CHAR(8)
    , [MEDPCD] CHAR(3)
    , [MEMABN] CHAR(8)
    , [MEMAA1] CHAR(5)
    , [MEMAA2] CHAR(5)
    , [MEMAA3] CHAR(5)
    , [MECYOR] CHAR(5)
    , [MEMAC1] CHAR(5)
    , [MEMAT1] CHAR(4)
    , [MESRPC] DECIMAL(11 , 7)
    , [MEBLCD] CHAR(1)
    , [MEMARQ] CHAR(1)
    , [MEMA1W] CHAR(2)
    , [MEMA1V] CHAR(1)
    , [MEMA2W] CHAR(2)
    , [MEMA2V] CHAR(4)
    , [MEMA3W] CHAR(2)
    , [MEMA3V] CHAR(1)
    , [MEPCFG] CHAR(1)
    , [MECNCD] CHAR(8)
    , [MEDTLU] DECIMAL(7 , 0)
    , [MEMALU] CHAR(10)
    , [MEMAP1] CHAR(1)
    , [MEMAP2] CHAR(1)
    , [MEMAP3] CHAR(1)
    , [MEMAP4] CHAR(1)
    , [MEMAS1] CHAR(1)
    , [MEMAS2] CHAR(10)
    , [MEMAS3] CHAR(1)
    , [MEMAS4] CHAR(10)
    , [MEMAIO] CHAR(1)
    , [MEMASK] CHAR(1)
    , [MEMAAU] CHAR(1)
    , [MEMAST] CHAR(1)
    , [MEMARW] CHAR(1)
    , [MEMAPR] CHAR(1)
    , [MEMACT] CHAR(1)
    , [MEMANR] CHAR(1)
    , [MEMAPD] DECIMAL(7 , 0) NULL
    , [MEMARM] CHAR(6)
    , [MEMARS] CHAR(3)
    , [MELMNO] CHAR(6)
    , [MELMSQ] CHAR(3)
    )

       
CREATE STATISTICS MISSING_STATS_MEBLCD ON #MAP_Policy_EndorsementStatusTMP(MEBLCD)
CREATE STATISTICS MISSING_STATS_MEBRNC ON #MAP_Policy_EndorsementStatusTMP(MEBRNC)
CREATE STATISTICS MISSING_STATS_MECNCD ON #MAP_Policy_EndorsementStatusTMP(MECNCD)
CREATE STATISTICS MISSING_STATS_MECYOR ON #MAP_Policy_EndorsementStatusTMP(MECYOR)
CREATE STATISTICS MISSING_STATS_MEDPCD ON #MAP_Policy_EndorsementStatusTMP(MEDPCD)
CREATE STATISTICS MISSING_STATS_MEDTLU ON #MAP_Policy_EndorsementStatusTMP(MEDTLU)
CREATE STATISTICS MISSING_STATS_MEDTSE ON #MAP_Policy_EndorsementStatusTMP(MEDTSE)
CREATE STATISTICS MISSING_STATS_MEEDNO ON #MAP_Policy_EndorsementStatusTMP(MEEDNO)
CREATE STATISTICS MISSING_STATS_MEEDNO_POLICY ON #MAP_Policy_EndorsementStatusTMP(MEEDNO_POLICY)
CREATE STATISTICS MISSING_STATS_MEEKDT ON #MAP_Policy_EndorsementStatusTMP(MEEKDT)
CREATE STATISTICS MISSING_STATS_MEELAN ON #MAP_Policy_EndorsementStatusTMP(MEELAN)
CREATE STATISTICS MISSING_STATS_MEELED ON #MAP_Policy_EndorsementStatusTMP(MEELED)
CREATE STATISTICS MISSING_STATS_MEELMS ON #MAP_Policy_EndorsementStatusTMP(MEELMS)
CREATE STATISTICS MISSING_STATS_MEELST ON #MAP_Policy_EndorsementStatusTMP(MEELST)
CREATE STATISTICS MISSING_STATS_MEETCD ON #MAP_Policy_EndorsementStatusTMP(MEETCD)
CREATE STATISTICS MISSING_STATS_MEEXTM ON #MAP_Policy_EndorsementStatusTMP(MEEXTM)
CREATE STATISTICS MISSING_STATS_MEICDT ON #MAP_Policy_EndorsementStatusTMP(MEICDT)
CREATE STATISTICS MISSING_STATS_MEINTM ON #MAP_Policy_EndorsementStatusTMP(MEINTM)
CREATE STATISTICS MISSING_STATS_MEKPSQ ON #MAP_Policy_EndorsementStatusTMP(MEKPSQ)
CREATE STATISTICS MISSING_STATS_MELMNO ON #MAP_Policy_EndorsementStatusTMP(MELMNO)
CREATE STATISTICS MISSING_STATS_MELMSQ ON #MAP_Policy_EndorsementStatusTMP(MELMSQ)
CREATE STATISTICS MISSING_STATS_MEMA1V ON #MAP_Policy_EndorsementStatusTMP(MEMA1V)
CREATE STATISTICS MISSING_STATS_MEMA1W ON #MAP_Policy_EndorsementStatusTMP(MEMA1W)
CREATE STATISTICS MISSING_STATS_MEMA2V ON #MAP_Policy_EndorsementStatusTMP(MEMA2V)
CREATE STATISTICS MISSING_STATS_MEMA2W ON #MAP_Policy_EndorsementStatusTMP(MEMA2W)
CREATE STATISTICS MISSING_STATS_MEMA3V ON #MAP_Policy_EndorsementStatusTMP(MEMA3V)
CREATE STATISTICS MISSING_STATS_MEMA3W ON #MAP_Policy_EndorsementStatusTMP(MEMA3W)
CREATE STATISTICS MISSING_STATS_MEMAA1 ON #MAP_Policy_EndorsementStatusTMP(MEMAA1)
CREATE STATISTICS MISSING_STATS_MEMAA2 ON #MAP_Policy_EndorsementStatusTMP(MEMAA2)
CREATE STATISTICS MISSING_STATS_MEMAA3 ON #MAP_Policy_EndorsementStatusTMP(MEMAA3)
CREATE STATISTICS MISSING_STATS_MEMAAU ON #MAP_Policy_EndorsementStatusTMP(MEMAAU)
CREATE STATISTICS MISSING_STATS_MEMABN ON #MAP_Policy_EndorsementStatusTMP(MEMABN)
CREATE STATISTICS MISSING_STATS_MEMAC1 ON #MAP_Policy_EndorsementStatusTMP(MEMAC1)
CREATE STATISTICS MISSING_STATS_MEMACT ON #MAP_Policy_EndorsementStatusTMP(MEMACT)
CREATE STATISTICS MISSING_STATS_MEMADE ON #MAP_Policy_EndorsementStatusTMP(MEMADE)
CREATE STATISTICS MISSING_STATS_MEMADS ON #MAP_Policy_EndorsementStatusTMP(MEMADS)
CREATE STATISTICS MISSING_STATS_MEMAI1 ON #MAP_Policy_EndorsementStatusTMP(MEMAI1)
CREATE STATISTICS MISSING_STATS_MEMAI2 ON #MAP_Policy_EndorsementStatusTMP(MEMAI2)
CREATE STATISTICS MISSING_STATS_MEMAIO ON #MAP_Policy_EndorsementStatusTMP(MEMAIO)
CREATE STATISTICS MISSING_STATS_MEMAIT ON #MAP_Policy_EndorsementStatusTMP(MEMAIT)
CREATE STATISTICS MISSING_STATS_MEMALU ON #MAP_Policy_EndorsementStatusTMP(MEMALU)
CREATE STATISTICS MISSING_STATS_MEMAMT ON #MAP_Policy_EndorsementStatusTMP(MEMAMT)
CREATE STATISTICS MISSING_STATS_MEMANR ON #MAP_Policy_EndorsementStatusTMP(MEMANR)
CREATE STATISTICS MISSING_STATS_MEMANU ON #MAP_Policy_EndorsementStatusTMP(MEMANU)
CREATE STATISTICS MISSING_STATS_MEMAP1 ON #MAP_Policy_EndorsementStatusTMP(MEMAP1)
CREATE STATISTICS MISSING_STATS_MEMAP2 ON #MAP_Policy_EndorsementStatusTMP(MEMAP2)
CREATE STATISTICS MISSING_STATS_MEMAP3 ON #MAP_Policy_EndorsementStatusTMP(MEMAP3)
CREATE STATISTICS MISSING_STATS_MEMAP4 ON #MAP_Policy_EndorsementStatusTMP(MEMAP4)
CREATE STATISTICS MISSING_STATS_MEMAPD ON #MAP_Policy_EndorsementStatusTMP(MEMAPD)
CREATE STATISTICS MISSING_STATS_MEMAPR ON #MAP_Policy_EndorsementStatusTMP(MEMAPR)
CREATE STATISTICS MISSING_STATS_MEMARM ON #MAP_Policy_EndorsementStatusTMP(MEMARM)
CREATE STATISTICS MISSING_STATS_MEMARQ ON #MAP_Policy_EndorsementStatusTMP(MEMARQ)
CREATE STATISTICS MISSING_STATS_MEMARS ON #MAP_Policy_EndorsementStatusTMP(MEMARS)
CREATE STATISTICS MISSING_STATS_MEMARW ON #MAP_Policy_EndorsementStatusTMP(MEMARW)
CREATE STATISTICS MISSING_STATS_MEMAS1 ON #MAP_Policy_EndorsementStatusTMP(MEMAS1)
CREATE STATISTICS MISSING_STATS_MEMAS2 ON #MAP_Policy_EndorsementStatusTMP(MEMAS2)
CREATE STATISTICS MISSING_STATS_MEMAS3 ON #MAP_Policy_EndorsementStatusTMP(MEMAS3)
CREATE STATISTICS MISSING_STATS_MEMAS4 ON #MAP_Policy_EndorsementStatusTMP(MEMAS4)
CREATE STATISTICS MISSING_STATS_MEMASE ON #MAP_Policy_EndorsementStatusTMP(MEMASE)
CREATE STATISTICS MISSING_STATS_MEMASK ON #MAP_Policy_EndorsementStatusTMP(MEMASK)
CREATE STATISTICS MISSING_STATS_MEMASN ON #MAP_Policy_EndorsementStatusTMP(MEMASN)
CREATE STATISTICS MISSING_STATS_MEMAST ON #MAP_Policy_EndorsementStatusTMP(MEMAST)
CREATE STATISTICS MISSING_STATS_MEMAT1 ON #MAP_Policy_EndorsementStatusTMP(MEMAT1)
CREATE STATISTICS MISSING_STATS_MEMATI ON #MAP_Policy_EndorsementStatusTMP(MEMATI)
CREATE STATISTICS MISSING_STATS_MEMAWD ON #MAP_Policy_EndorsementStatusTMP(MEMAWD)
CREATE STATISTICS MISSING_STATS_MEMJCD ON #MAP_Policy_EndorsementStatusTMP(MEMJCD)
CREATE STATISTICS MISSING_STATS_MEMNCD ON #MAP_Policy_EndorsementStatusTMP(MEMNCD)
CREATE STATISTICS MISSING_STATS_MENRGU ON #MAP_Policy_EndorsementStatusTMP(MENRGU)
CREATE STATISTICS MISSING_STATS_MEOGIC ON #MAP_Policy_EndorsementStatusTMP(MEOGIC)
CREATE STATISTICS MISSING_STATS_MEPCFG ON #MAP_Policy_EndorsementStatusTMP(MEPCFG)
CREATE STATISTICS MISSING_STATS_MEPNSN ON #MAP_Policy_EndorsementStatusTMP(MEPNSN)
CREATE STATISTICS MISSING_STATS_MEPORF ON #MAP_Policy_EndorsementStatusTMP(MEPORF)
CREATE STATISTICS MISSING_STATS_MEPRCO ON #MAP_Policy_EndorsementStatusTMP(MEPRCO)
CREATE STATISTICS MISSING_STATS_MESRPC ON #MAP_Policy_EndorsementStatusTMP(MESRPC)
CREATE STATISTICS MISSING_STATS_MESSCD ON #MAP_Policy_EndorsementStatusTMP(MESSCD)
CREATE STATISTICS MISSING_STATS_MEUWYR ON #MAP_Policy_EndorsementStatusTMP(MEUWYR)
CREATE STATISTICS MISSING_STATS_NATIVE ON #MAP_Policy_EndorsementStatusTMP([NATIVE])



	
-- First Insert from ZUMEDF00_MasterEndorsement only records that do not exist in ZUMADF00_Master.
-- ZUMEDF00_MasterEndorsement has duplicate records to the records in ZUMADF00_Master, but they will be out of date
-- We will insert the ZUMADF00_Master records in a later step.

INSERT  INTO #MAP_Policy_EndorsementStatusTMP
        ( MEMANU
        , MEMASE
        , MEEDNO
        , MEEDNO_POLICY
        , MEELST
        , -- Endorsement Start Date
          MEELED
        , -- Endorsement End Date
          MEETCD
        , -- Endorsement Type Code
          MEELAN
        , -- Authorised User as400 profile
          MEDTSE
        , -- Authorised Date
          MEELMS
        , -- Policy Endorsement Status
          NATIVE
        , -- Native record flag = "N" for 'created' records.
          MEMATI
        , MEMADS
        , MEMADE
        , MEMAMT
        , MESSCD
        , MEPRCO
        , MEKPSQ
        , MEMAI1
        , MEMAI2
        , MENRGU
        , MEICDT
        , MEUWYR
        , MEOGIC
        , MEEKDT
        , MEMAWD
        , MEINTM
        , MEEXTM
        , MEPORF
        , MEMASN
        , MEMJCD
        , MEMNCD
        , MEMAIT
        , MEPNSN
        , MEBRNC
        , MEDPCD
        , MEMABN
        , MEMAA1
        , MEMAA2
        , MEMAA3
        , MECYOR
        , MEMAC1
        , MEMAT1
        , MESRPC
        , MEBLCD
        , MEMARQ
        , MEMA1W
        , MEMA1V
        , MEMA2W
        , MEMA2V
        , MEMA3W
        , MEMA3V
        , MEPCFG
        , MECNCD
        , MEDTLU
        , MEMALU
        , MEMAP1
        , MEMAP2
        , MEMAP3
        , MEMAP4
        , MEMAS1
        , MEMAS2
        , MEMAS3
        , MEMAS4
        , MEMAIO
        , MEMASK
        , MEMAAU
        , MEMAST
        , MEMARW
        , MEMAPR
        , MEMACT
        , MEMANR
        , MEMAPD
        , MEMARM
        , MEMARS
        , MELMNO
        , MELMSQ
	  )
        SELECT  MEMANU
              , MEMASE
              , MEEDNO
              , MEEDNO
              , --Policy endorsement is the same as the master endorsement for records in ZUMEDF00
                ELELED
              ,  -- Use the endorsement start date
	--	ELELST,	
                MEMADE
              , -- Use the policy End date for endorsement end date. 
			 --It has the correct pairing of expiry to the next endorsement's start date.
                ELETCD
              , -- Endorsement Type Code
                ELELAN
              , -- Authorised User as400 profile
                ELDTSE
              , -- Authorised Date
                CASE -- if the master is flagged as "cancelled" then set to cancelled unless this is the "current" endorsement.
                     WHEN MEMAMT = '2' AND ELELMS <> '1' THEN MEMAMT
                     ELSE ELELMS
                END AS EndStatus
              , -- The "Policy" Endorsement status
                'Y'
              , MEMATI
              , MEMADS
              , MEMADE
              , MEMAMT
              , MESSCD
              , MEPRCO
              , MEKPSQ
              , MEMAI1
              , MEMAI2
              , MENRGU
              , MEICDT
              , MEUWYR
              , MEOGIC
              , MEEKDT
              , MEMAWD
              , MEINTM
              , MEEXTM
              , MEPORF
              , MEMASN
              , MEMJCD
              , MEMNCD
              , MEMAIT
              , MEPNSN
              , MEBRNC
              , MEDPCD
              , MEMABN
              , MEMAA1
              , MEMAA2
              , MEMAA3
              , MECYOR
              , MEMAC1
              , MEMAT1
              , MESRPC
              , MEBLCD
              , MEMARQ
              , MEMA1W
              , MEMA1V
              , MEMA2W
              , MEMA2V
              , MEMA3W
              , MEMA3V
              , MEPCFG
              , MECNCD
              , MEDTLU
              , MEMALU
              , MEMAP1
              , MEMAP2
              , MEMAP3
              , MEMAP4
              , MEMAS1
              , MEMAS2
              , MEMAS3
              , MEMAS4
              , MEMAIO
              , MEMASK
              , MEMAAU
              , MEMAST
              ,  -- The "Master record" endorsement status
                MEMARW
              , MEMAPR
              , MEMACT
              , MEMANR
              , MEMAPD
              , MEMARM
              , MEMARS
              , MELMNO
              , MELMSQ
        FROM    SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement M
                INNER JOIN SRC_GENIUS_DB.dbo.ZUELDF00_EndorsementLog L ON MEMANU = ELMANU AND MEMASE = ELMASE AND MEEDNO = ELEDNO
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ON MEMANU = MAMANU AND MEMASE = MAMASE AND MEEDNO = MAMAEO
        WHERE   MAMANU IS NULL	


	---*******************************
	-- Now lets insert the ZUMADF00_Master records
	
INSERT  INTO #MAP_Policy_EndorsementStatusTMP
        ( MEMANU
        , MEMASE
        , MEEDNO
        , MEEDNO_POLICY
        , MEELST
        , -- Endorsement Start Date
          MEELED
        , -- Endorsement End Date
          MEETCD
        , -- Endorsement Type Code
          MEELAN
        , -- Authorised User as400 profile
          MEDTSE
        , -- Authorised Date
          MEELMS
        , -- Policy Endorsement Status
          NATIVE
        , -- Native record flag = "N" for 'created' records.
          MEMATI
        , MEMADS
        , MEMADE
        , MEMAMT
        , MESSCD
        , MEPRCO
        , MEKPSQ
        , MEMAI1
        , MEMAI2
        , MENRGU
        , MEICDT
        , MEUWYR
        , MEOGIC
        , MEEKDT
        , MEMAWD
        , MEINTM
        , MEEXTM
        , MEPORF
        , MEMASN
        , MEMJCD
        , MEMNCD
        , MEMAIT
        , MEPNSN
        , MEBRNC
        , MEDPCD
        , MEMABN
        , MEMAA1
        , MEMAA2
        , MEMAA3
        , MECYOR
        , MEMAC1
        , MEMAT1
        , MESRPC
        , MEBLCD
        , MEMARQ
        , MEMA1W
        , MEMA1V
        , MEMA2W
        , MEMA2V
        , MEMA3W
        , MEMA3V
        , MEPCFG
        , MECNCD
        , MEDTLU
        , MEMALU
        , MEMAP1
        , MEMAP2
        , MEMAP3
        , MEMAP4
        , MEMAS1
        , MEMAS2
        , MEMAS3
        , MEMAS4
        , MEMAIO
        , MEMASK
        , MEMAAU
        , MEMAST
        , MEMARW
        , MEMAPR
        , MEMACT
        , MEMANR
        , 
	--	MEMAPD, do not have a source for current policies
          MEMARM
        , MEMARS
        , MELMNO
        , MELMSQ
        )
        SELECT  MAMANU
              , MAMASE
              , MAMAEO
              , MAMAEO
              , --Policy endorsement is the same as the master endorsement for records in ZUMADF00
                ELELED
              , -- Use the endorsement start date
		--ELELST,	
                MAMADE
              , -- Use the policy End date for endorsement end date. 
		 --It has the correct pairing of expiry to the next endorsement's start date.
                ELETCD
              , -- Endorsement Type Code
                ELELAN
              , -- Authorised User as400 profile
                ELDTSE
              , -- Authorised Date
                CASE -- if the master is flagged as "cancelled" then set to cancelled unless this is the "current" endorsement.
                     WHEN MAMAMT = '2' AND ELELMS <> '1' THEN MAMAMT
                     ELSE ELELMS
                END AS EndStatus
              , -- The "Policy" Endorsement status
                'Y'
              , MAMATI
              , MAMADS
              , MAMADE
              , MAMAMT
              , MASSCD
              , MAMAPC
              , MAMAPS
              , MAMAI1
              , MAMAI2
              , MAMANG
              , MAICDT
              , MAUWYR
              , MAOGIC
              , MAEKDT
              , MAMAWD
              , MAINTM
              , MAEXTM
              , MAPORF
              , MAMASN
              , MAMJCD
              , MAMNCD
              , MAMAIT
              , MAPNSN
              , MABRNC
              , MADPCD
              , MAMABN
              , MAMAA1
              , MAMAA2
              , MAMAA3
              , MACYOR
              , MAMAC1
              , MAMAT1
              , MASRPC
              , MABLCD
              , MAMARQ
              , MAMA1W
              , MAMA1V
              , MAMA2W
              , MAMA2V
              , MAMA3W
              , MAMA3V
              , MAPCFG
              , MACNCD
              , ISNULL(MEDTLU , MADTLU)
              , MAMALU
              , MAMAP1
              , MAMAP2
              , MAMAP3
              , MAMAP4
              , MAMAS1
              , MAMAS2
              , MAMAS3
              , MAMAS4
              , MAMAIO
              , MAMASK
              , MAMAAU
              , MAMAST
              , MAMARW
              , MAMAPR
              , MAMACT
              , MAMANR
              , MAMARM
              , MAMARS
              , MALMNO
              , MALMSQ
        FROM    SRC_GENIUS_DB.dbo.ZUMADF00_Master
                INNER JOIN SRC_GENIUS_DB.dbo.ZUELDF00_EndorsementLog L ON MAMANU = ELMANU AND MAMASE = ELMASE AND MAMAEO = ELEDNO
                LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ON MAMANU = MEMANU AND MAMASE = MEMASE AND MAMAEO = MEEDNO
	


---*******************************
-- Here is the tricky part. We are going to fill the gaps in the endorsement sequence 
-- by duplicating the last known endorsement up until the next valid endorsement number.
-- This is accomplished by outer joining ZUELDF00_EndorsementLog to EDW_Staging.dbo.MAP_Policy_EndorsementStatusTMP
-- and identifying the endorsement records that are missing from EDW_Staging.dbo.MAP_Policy_EndorsementStatusTMP.
-- This is result is then joined again to EDW_Staging.dbo.MAP_Policy_EndorsementStatusTMP to identify which records to duplicate
-- The "Policy" endorsement number and endorsement dates etc are pulled from ZUELDF00_EndorsementLog.

-- Example 
--  Actual Master Endorsements			Endorsement Entries in ZUEL (End Log) 	Created Endorsement entries
--		000										000
--												001									001 (duplicate of 000)
--												002									002 (duplicate of 000)
--		003										003
--



INSERT  INTO #MAP_Policy_EndorsementStatusTMP
        ( MEMANU
        , MEMASE
        , MEEDNO
        , MEEDNO_POLICY
        , MEELST
        , -- Endorsement Start Date
          MEELED
        , -- Endorsement End Date
          MEETCD
        , -- Endorsement Type Code
          MEELAN
        , -- Authorised User as400 profile
          MEDTSE
        , -- Authorised Date
          MEELMS
        , -- Policy Endorsement Status
          NATIVE
        , -- Native record flag = "N" for 'created' records.
          MEMATI
        , MEMADS
        , MEMADE
        , MEMAMT
        , MESSCD
        , MEPRCO
        , MEKPSQ
        , MEMAI1
        , MEMAI2
        , MENRGU
        , MEICDT
        , MEUWYR
        , MEOGIC
        , MEEKDT
        , MEMAWD
        , MEINTM
        , MEEXTM
        , MEPORF
        , MEMASN
        , MEMJCD
        , MEMNCD
        , MEMAIT
        , MEPNSN
        , MEBRNC
        , MEDPCD
        , MEMABN
        , MEMAA1
        , MEMAA2
        , MEMAA3
        , MECYOR
        , MEMAC1
        , MEMAT1
        , MESRPC
        , MEBLCD
        , MEMARQ
        , MEMA1W
        , MEMA1V
        , MEMA2W
        , MEMA2V
        , MEMA3W
        , MEMA3V
        , MEPCFG
        , MECNCD
        , MEDTLU
        , MEMALU
        , MEMAP1
        , MEMAP2
        , MEMAP3
        , MEMAP4
        , MEMAS1
        , MEMAS2
        , MEMAS3
        , MEMAS4
        , MEMAIO
        , MEMASK
        , MEMAAU
        , MEMAST
        , MEMARW
        , MEMAPR
        , MEMACT
        , MEMANR
        , MEMAPD
        , MEMARM
        , MEMARS
        , MELMNO
        , MELMSQ
	  )
        SELECT  MEMANU
              , MEMASE
              , MEEDNO
              , -- The "Master" endorsement level
                ELEDNO
              , ELELED
              , -- Endorsement Start Date ; we have to use th ZUEL values
                ELELST
              , -- Endorsement End Date ; we have to use th ZUEL values
                ELETCD
              , -- Endorsement Type Code
                ELELAN
              , -- Authorised User as400 profile
                ELDTSE
              , -- Authorised Date
                CASE -- if the master is flagged as "cancelled" then set to cancelled unless this is the "current" endorsement.
                     WHEN MEMAMT = '2' AND ELELMS <> '1' THEN MEMAMT
                     ELSE ELELMS
                END AS EndStatus
              , -- The "Policy" Endorsement status
                'N'
              ,	-- This is NOT a native Genius record.
                MEMATI
              , MEMADS
              , MEMADE
              , MEMAMT
              , MESSCD
              , MEPRCO
              , MEKPSQ
              , MEMAI1
              , MEMAI2
              , MENRGU
              , MEICDT
              , MEUWYR
              , MEOGIC
              , MEEKDT
              , MEMAWD
              , MEINTM
              , MEEXTM
              , MEPORF
              , MEMASN
              , MEMJCD
              , MEMNCD
              , MEMAIT
              , MEPNSN
              , MEBRNC
              , MEDPCD
              , MEMABN
              , MEMAA1
              , MEMAA2
              , MEMAA3
              , MECYOR
              , MEMAC1
              , MEMAT1
              , MESRPC
              , MEBLCD
              , MEMARQ
              , MEMA1W
              , MEMA1V
              , MEMA2W
              , MEMA2V
              , MEMA3W
              , MEMA3V
              , MEPCFG
              , MECNCD
              , MEDTLU
              , MEMALU
              , MEMAP1
              , MEMAP2
              , MEMAP3
              , MEMAP4
              , MEMAS1
              , MEMAS2
              , MEMAS3
              , MEMAS4
              , MEMAIO
              , MEMASK
              , MEMAAU
              , MEMAST
              , MEMARW
              , MEMAPR
              , MEMACT
              , MEMANR
              , MEMAPD
              , MEMARM
              , MEMARS
              , MELMNO
              , MELMSQ
        FROM    #MAP_Policy_EndorsementStatusTMP
                INNER JOIN (	
			-- This SubSelect provides a list of endorsements that need to be to be duplicated
			-- and the appropriate endorsement details required to properly label the endorsement.
                             SELECT ELMANU
                                  , ELMASE
                                  , ELEDNO
                                  , ELELED
                                  , ELELST
                                  , ELETCD
                                  , ELELAN
                                  , ELDTSE
                                  , ELELMS
                                  , MAX(B.meedno) AS DupeEnd
                             FROM   ( SELECT    ELMANU
                                              , ELMASE
                                              , ELEDNO
                                              , ELELED
                                              , ELELST
                                              , ELETCD
                                              , ELELAN
                                              , ELDTSE
                                              , ELELMS
                                              , MEEDNO
                                      FROM      SRC_GENIUS_DB.dbo.ZUELDF00_EndorsementLog L
                                                LEFT OUTER JOIN #MAP_Policy_EndorsementStatusTMP ON ELMANU = MEMANU AND ELMASE = MEMASE AND ELEDNO = MEEDNO
                                      WHERE     memanu IS NULL
			--order by elmanu, ELmase, eledno
                                      
                                    ) AS NullSource
                                    INNER JOIN #MAP_Policy_EndorsementStatusTMP b ON NullSource.elmanu = b.memanu AND NullSource.elmase = b.memase AND b.meedno < NullSource.eledno
                             GROUP BY ELMANU
                                  , ELMASE
                                  , ELEDNO
                                  , ELELED
                                  , ELELST
                                  , ELETCD
                                  , ELELAN
                                  , ELELMS
                                  , ELDTSE
                           ) AS DupeEndList ON elmanu = memanu AND elmase = memase AND dupeend = meedno
	


	-- Now insert the "Non TIRS" records only from the temporary table
	
INSERT  INTO EDW_STAGING.dbo.MAP_POLICY_ZUME
        SELECT  *
        FROM    #MAP_Policy_EndorsementStatusTMP
        WHERE   MEPRCO NOT LIKE 'AW%'



UPDATE  a
SET     A.meelms = 9
FROM    EDW_STAGING.dbo.MAP_POLICY_ZUME A
        INNER JOIN EDW_STAGING.dbo.MAP_POLICY_ZUME B ON A.MEmanu = b.MEmanu AND a.MEmase = b.MEmase AND A.meelst = B.meelst AND a.MEedno_POLICY < b.MEEdno_POLICY
WHERE   A.meelms <> 2 AND B.meelms <> 2


-- Now ensure that the endorsement dates "dovetail" properly

UPDATE  a
SET     A.MEELED = CASE WHEN A.MEELST >= B.MEELST THEN A.MEELST
                        ELSE B.MEELST - 1
                   END
FROM    EDW_STAGING.dbo.MAP_POLICY_ZUME A
        LEFT OUTER JOIN EDW_STAGING.dbo.MAP_POLICY_ZUME B ON A.MEmanu = b.MEmanu AND a.MEmase = b.MEmase AND a.MEedno_POLICY + 1 = b.MEEdno_POLICY
WHERE   A.meelms <> 2 AND B.meelms <> 2 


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

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

