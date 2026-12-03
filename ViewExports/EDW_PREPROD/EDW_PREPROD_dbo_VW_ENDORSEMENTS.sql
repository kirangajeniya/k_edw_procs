
/*****************************************************************************
**
**          Date:       Author:			Description:
**          ----------  ------------	---------------------------------------
**          2017-10-10  Chris OT		Initial Creation 
**          2018-01-05  Chris OT		improved performance      
******************************************************************************/
CREATE VIEW [dbo].[VW_ENDORSEMENTS]
AS 
WITH    OBPolicyWritten
          AS ( SELECT   /*p.sPolicyNo,*/
                        MPD.BE_ID [MSTR_PLCY_OID] ,
                        p.spolicyreference ,
                        ps.sSectionReference ,
                        ps.lPolicyKey ,
                        ps.lPolicyActivityKey ,
                        pa.nVersion ,
                        [MAP_TIME_TRX_DATE].BE_ID AUTH_DAY_OID ,
                        CAST(CAST(AuditStateTransitions.dtTransition AS DATE) AS DATETIME) WrittenDate ,
                        [SecurityUsers].sFullName WrittenBy ,
                        COALESCE(ps.sTerrorismComments, 'Uncoded') AS TerrorismComments ,
                        COALESCE(ta.sTypeOfTerrorismArrangement, 'Uncoded') AS TypeOfTerrorismArrangement 
               FROM     [SRC_LLOYDS_DB].[dbo].policy p
                        JOIN [SRC_LLOYDS_DB].[dbo].policyactivity pa ON p.lpolicykey = pa.lpolicykey 
                        /* section not reqd
						--LEFT OUTER JOIN [SRC_LLOYDS_DB].[dbo].policysection ps ON 1 = 1
                        --                                      AND p.lpolicykey = ps.lpolicykey
                        --                                      AND pa.lPolicyActivityKey = ps.lPolicyActivityKey */
                        JOIN [SRC_LLOYDS_DB].[dbo].[AuditStateTransitions] ON lInstanceKey = pa.lPolicyActivityKey
                        JOIN [SRC_LLOYDS_DB].[dbo].EntitystateMembers ON EntitystateMembers.lEntityStateMemberKey = AuditStateTransitions.lEntityStateMemberKey
                        JOIN [SRC_LLOYDS_DB].[dbo].[SecurityUsers] ON [SecurityUsers].lSecurityUserKey = AuditStateTransitions.lSecurityUserKey
                        JOIN SRC_LLOYDS_DB.dbo.PolicySection ps ON pa.lPolicyKey = ps.lPolicyKey
                                                              AND pa.lPolicyActivityKey = ps.lPolicyActivityKey
                        LEFT JOIN SRC_LLOYDS_DB.dbo.TypeOfTerrorismArrangement ta ON ta.lTypeOfTerrorismArrangementKey = ps.lTerrorismArrangementKey
                        JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON /* policy_source = 'OPENBOX'		-- be_id is faster than this.													
                                                             --AND p.sPolicyReference COLLATE DATABASE_DEFAULT  = MPD.PLCY_NBR-- 
															--  AND ps.sSectionReference COLLATE DATABASE_DEFAULT = mpd.SECT_TYPE  */
                                                               mpd.BE_ID = 'LSD'
                                                              + CAST(ps.lOriginalPolicySectionKey AS VARCHAR(9)) /*use pol sect det BE_ID */
                        INNER JOIN EDW_PREPROD.dbo.lookup_time_period [MAP_TIME_TRX_DATE] ON [MAP_TIME_TRX_DATE].JoinDate = CAST(CAST(AuditStateTransitions.dtTransition AS DATE) AS DATETIME)
               WHERE    1 = 1
                        AND AuditStateTransitions.lEntityStateMemberKey = 2304 /*Written*/
						--AND MAP_TIME_TRX_DATE.JoinDate BETWEEN '2017-12-16' AND '2017-12-31'
							 /* -- AND p.spolicyreference = 'P00074Q10A'
							    -- AND ta.sTypeOfTerrorismArrangement LIKE 'Pool%' AND ps.dPoolRePremiumZoneA IS NOT null
							    -- ORDER BY 2,3,4   testing*/
             ),
        GeniusStart
          AS ( SELECT   MPD.BE_ID [MSTR_PLCY_OID] ,
                        MST.MAPORF AS Master_Reference ,
                        MPD.MSTR_PLCY_CD ,
                        MPD.MSTR_PLCY_CD_1 ,
                        MPD.MSTR_PLCY_CD_2 ,
                        MPD.MSTR_PLCY_CD_3 ,
                        ELEDNO [ENDORSEMENT_NUMBER] ,
                        ELDTSE EndorsementDateNum ,
                        [MAP_TIME_TRX_DATE].BE_ID AUTH_DAY_OID ,
                        CONVERT(DATETIME, CAST(ELDTSE + 19000000 AS VARCHAR(10)), 112) WrittenDate ,
                        ELELAN AuthByID ,
                        [NANANM] AuthBy ,
                        ELMANU ,
                        ELMASE ,
                        ENRKRS ,
                        ENSDSQ ,
                        CECVSQ ,
                        CEEDNO ,
                        M0EDSG ,	
                        CEPRCO ,
                        CEKPSQ ,
                        CECTCC CoverageCategory ,
                        CECTCO CoverageTypeCode ,
                        KTCTLN COVERAGE_TYPE ,
                        CESTDT CovStartDate ,
                        CEENDT CovEndDate ,
                        CEDGSQ 
               FROM     SRC_GENIUS_DB.dbo.ZUELDF00_EndorsementLog EL
                        JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master MST ON EL.ELMANU = MST.MAMANU
                                                              AND EL.ELMASE = MST.MAMASE
                        JOIN [SRC_GENIUS_DB].[dbo].[ZNNADF00_Name] Z_NAME ON EL.ELELAN = Z_NAME.NANACD
                                                              AND NANAFG = 2
                        LEFT OUTER JOIN [SRC_GENIUS_DB].[dbo].ZUENDF00_SectionDetEndorsement ON 1 = 1
                                                              AND ELMANU = ENMANU
                                                              AND ELMASE = ENMASE
                                                              AND ELEDNO = ENEDNO
                        LEFT JOIN SRC_GENIUS_DB.dbo.ZUCEDF00_CoverageEndorsement ON 1 = 1
                                                              AND ELMANU = CEMANU
                                                              AND ELMASE = CEMASE
                                                              AND ELEDNO = CEEDNO
                        LEFT JOIN SRC_GENIUS_DB.dbo.ZHKTDF00_CoverageType ON 1 = 1
                                                              AND CECTCC = KTCTCC
                                                              AND CECTCO = KTCTCO
                        LEFT JOIN SRC_GENIUS_DB.dbo.ZUM0DF00 /* Coverage to E/D Link */ ON 1 = 1
                                                              AND CEMANU = M0MANU
                                                              AND CEMASE = M0MASE
                                                              AND CERKRS = M0RKRS
                                                              AND CESDSQ = M0SDSQ
                                                              AND CECVSQ = M0CVSQ
                        LEFT JOIN SRC_GENIUS_DB.dbo.ZUMZDF00 ON 1 = 1  /*extn detail version*/
                                                              AND M0EDSG = MZEDSG
                                                              AND ELEDNO = MZVENM  /* endorsement No.*/
                        LEFT JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MPD ON 1 = 1
                                                              AND policy_source = 'GENIUS'
                                                              AND MPD.MSTR_PLCY_CD = ELMANU COLLATE DATABASE_DEFAULT
                                                              + ELMASE COLLATE DATABASE_DEFAULT
                                                              AND ( ( ( MPD.MSTR_PLCY = MPD.BE_ID
                                                              OR MPD.MSTR_PLCY_2 = MPD.BE_ID
                                                              )
                                                              AND COALESCE(ENRKRS,
                                                              CERKRS, '$NOOID') = '$NOOID'
                                                              ) /*Policy and sect det level */
                                                              OR ( MPD.MSTR_PLCY_2 = MPD.BE_ID
                                                              AND COALESCE(CERKRS,
                                                              '$NOOID') = '$NOOID'  /*Sect Det level */
                                                              AND MPD.MSTR_PLCY_CD_2 = ENMANU COLLATE DATABASE_DEFAULT
                                                              + ENMASE COLLATE DATABASE_DEFAULT
                                                              + ENRKRS COLLATE DATABASE_DEFAULT
                                                              + ENSDSQ COLLATE DATABASE_DEFAULT
                                                              )
                                                              OR ( MPD.MSTR_PLCY_2 = MPD.BE_ID /*attach at Sect Det Level */
                                                              AND MPD.MSTR_PLCY_CD_2 = CEMANU COLLATE DATABASE_DEFAULT
                                                              + CEMASE COLLATE DATABASE_DEFAULT
                                                              + CERKRS COLLATE DATABASE_DEFAULT
                                                              + CESDSQ COLLATE DATABASE_DEFAULT
                                                              /*+ CECVSQ COLLATE DATABASE_DEFAULT ignore and therefore attach at sect det level*/
                                                              )
                                                              )
                        LEFT JOIN EDW_PREPROD.dbo.lookup_time_period [MAP_TIME_TRX_DATE] ON [MAP_TIME_TRX_DATE].JoinDate = CASE
                                                              WHEN ELDTSE = 0
                                                              THEN '1901-01-01'
                                                              ELSE CONVERT(DATETIME, CAST(ELDTSE
                                                              + 19000000 AS VARCHAR(10)), 112)
                                                              END
               WHERE    1 = 1
                        AND ELDTSE <> 0
             ),
        END_CTE
          AS ( SELECT   'OPENBOX' AS PolicySource ,
                        OBPolicyWritten.MSTR_PLCY_OID ,
                        OBPolicyWritten.lPolicyKey ,
                        OBPolicyWritten.lPolicyActivityKey ,
                        CAST(OBPolicyWritten.nVersion AS VARCHAR(10)) COLLATE Latin1_General_CI_AI ENDORSEMENT_NUMBER ,
                        OBPolicyWritten.AUTH_DAY_OID ,
                        OBPolicyWritten.WrittenDate AUTH_DATE ,
                        OBPolicyWritten.WrittenBy COLLATE Latin1_General_CI_AI AUTH_BY ,
                        ' ' AS ELMANU ,
                        ' ' AS ELMASE ,
                        ' ' AS ENRKRS ,
                        ' ' AS ENSDSQ ,
                        ' ' AS CECVSQ ,
                        ' ' AS CEEDNO ,
                        NULL AS M0EDSG ,
                        ' ' AS CEPRCO ,
                        ' ' AS CEKPSQ ,
                        'N/A' COVERAGE_TYPE ,
                        OBPolicyWritten.TerrorismComments ,
                        OBPolicyWritten.TypeOfTerrorismArrangement 
               FROM     OBPolicyWritten
               UNION ALL
               SELECT   'GENIUS' AS PolicySource ,
                        GeniusStart.MSTR_PLCY_OID AS MSTR_PLCY_OID ,
                        NULL AS lPolicyKey ,
                        NULL AS lPolicyActivityKey ,
                        GeniusStart.ENDORSEMENT_NUMBER ,
                        GeniusStart.AUTH_DAY_OID ,
                        GeniusStart.WrittenDate AS AUTH_DATE ,
                        GeniusStart.AuthBy AS AUTH_BY ,
                        GeniusStart.ELMANU ,
                        GeniusStart.ELMASE ,
                        GeniusStart.ENRKRS ,
                        GeniusStart.ENSDSQ ,
                        GeniusStart.CECVSQ ,
                        GeniusStart.CEEDNO ,
                        GeniusStart.M0EDSG ,
                        GeniusStart.CEPRCO ,
                        GeniusStart.CEKPSQ ,
                        GeniusStart.COVERAGE_TYPE ,
                        ' ' AS TerrorismComments ,
                        ' ' AS TypeOfTerrorismArrangement 
               FROM     GeniusStart GeniusStart
             )
    SELECT  PolicySource,
			[MSTR_PLCY_OID] ,
            lPolicyKey ,
            lPolicyActivityKey ,
            [ENDORSEMENT_NUMBER] ,
            [AUTH_DAY_OID] ,
            [AUTH_DATE] ,
            [AUTH_BY] ,
            [ELMANU] ,
            [ELMASE] ,
            [ENRKRS] ,
            [ENSDSQ] ,
            [CECVSQ] ,
            [CEEDNO] ,
            [M0EDSG] ,
            [CEPRCO] ,
            [CEKPSQ] ,
            [COVERAGE_TYPE] ,
            TerrorismComments ,
            TypeOfTerrorismArrangement ,
            ROW_NUMBER() OVER ( PARTITION BY PolicySource,[MSTR_PLCY_OID], [AUTH_DATE] ORDER BY [ENDORSEMENT_NUMBER] DESC, CECVSQ DESC ) 
			[COUNT_PER_POLICY_DAY]
    FROM    END_CTE
			--	WHERE [AUTH_DATE] BETWEEN '2017-09-01' AND '2017-09-30' */ /*testing only*/
			;
