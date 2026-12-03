
--------------------------------------------------------------------------------
-- View: dbo.VW_PARTICIPANT
--------------------------------------------------------------------------------
-- 2016-09-30 Kevin Broderick Create view for COT
-- 2023-02-03 ststeedman      IP2-86 Part 2 - 710 - Adhoc Reports to help find Allocation defects - Add participant.part_ctry
--------------------------------------------------------------------------------      
CREATE VIEW [dbo].[VW_PARTICIPATION]
AS 
SELECT  PARTICIPANT.PART_NAME COLLATE Latin1_General_CI_AI ParticipantName2 ,
        PARTICIPANT.PART_LEGAL_NM COLLATE Latin1_General_CI_AI ParticipantLegalName ,
 --     PARTICIPANT.PART_GROUP ,
        PARTICIPANT_GROUP.CONFORMED_NAME ,
        PARTICIPANT_GROUP.PART_AM_BEST ,
        PARTICIPANT_GROUP.PART_GROUP ,
        PARTICIPANT_GROUP.SECURITY_GROUP ,
        PARTICIPANT_GROUP.FINANCIAL_RATING_AMBEST ,
        PARTICIPANT_GROUP.FINANCIAL_RATING_SP ,
        LOOKUP_PARTICIPATION.PolicyNumber  COLLATE Latin1_General_CI_AI [CEDED_PLCY_NBR2] ,
        LOOKUP_PARTICIPATION.DirectPolicyNumber COLLATE Latin1_General_CI_AI [DIRECT_PLCY_NBR2] ,
        LOOKUP_PARTICIPATION.ParticipantNameCode COLLATE Latin1_General_CI_AI PARTICIPANTCODE2 ,
        LOOKUP_PARTICIPATION.ProductPartGroupSeq ,
        ( SELECT    COUNT(DISTINCT PART3.ProductPartGroupSeq)
          FROM      [EDW_PREPROD].dbo.LOOKUP_PARTICIPATION PART3
          WHERE     PART3.PolicyNumber = LOOKUP_PARTICIPATION.PolicyNumber
                    AND ( PART3.BrokerInsurer = 'INSURER'
                          OR PART3.PolicySource = 'OPENBOX'
                        )
                    AND PART3.HasMinors = 'N'
        ) AS CountPartGroups ,
        ( SELECT    MAX(ProductPartGroupSeq)
          FROM      [EDW_PREPROD].dbo.LOOKUP_PARTICIPATION PART2
          WHERE     PART2.PolicyNumber = LOOKUP_PARTICIPATION.PolicyNumber
                    AND ( PART2.BrokerInsurer = 'INSURER'
                          OR PART2.PolicySource = 'OPENBOX'
                        )
                    AND PART2.HasMinors = 'N'
        ) AS MaxProductPartGroupSeq ,
        ( SELECT    MAX(COALESCE(DirectPolicyNumber, 'x'))
          FROM      [EDW_PREPROD].dbo.LOOKUP_PARTICIPATION PART2
          WHERE     PART2.PolicyNumber = LOOKUP_PARTICIPATION.PolicyNumber
                    AND ( PART2.BrokerInsurer = 'INSURER'
                          OR PART2.PolicySource = 'OPENBOX'
                        )
                    AND PART2.HasMinors = 'N'
        ) AS MaxDirectPolicyNumber ,
        LEFT(LOOKUP_PARTICIPATION.PolicyMasterNumber
             + LOOKUP_PARTICIPATION.PolicyMasterSequence + '0'
             + CAST(LOOKUP_PARTICIPATION.ProductPartGroupSeq + 1 AS CHARACTER),
             11) Plcy_SECT_CD_ ,
        LEFT(LOOKUP_PARTICIPATION.PolicyMasterNumber
             + LOOKUP_PARTICIPATION.PolicyMasterSequence, 11) MSTR_Plcy_CD_ ,
        LOOKUP_PARTICIPATION.EffectiveDate ,
        LOOKUP_PARTICIPATION.ExpiryDate ,
        CAST(YEAR(LOOKUP_PARTICIPATION.EffectiveDate) * 1000
        + MONTH(LOOKUP_PARTICIPATION.EffectiveDate) AS CHAR(7)) EffSunPeriodStart ,
        CAST(YEAR(LOOKUP_PARTICIPATION.ExpiryDate) * 1000
        + MONTH(LOOKUP_PARTICIPATION.ExpiryDate) AS CHAR(7)) EffSunPeriodEnd ,
        MAX(LOOKUP_PARTICIPATION.TotalPercentExcludingAW) AS TotalPercentExcludingAW ,
        SUM(LOOKUP_PARTICIPATION.ParticipantPercentExcludingAW) AS ParticipantPercentExcludingAW ,
        SUM(LOOKUP_PARTICIPATION.ShareOfWholePct) AS ShareOfWholePct ,
        ( SELECT    SUM(COALESCE(PART4.ShareOfWholePct, 0))
          FROM      [EDW_PREPROD].dbo.LOOKUP_PARTICIPATION PART4
          WHERE     PART4.PolicyNumber = LOOKUP_PARTICIPATION.PolicyNumber
                    AND PART4.ProductPartGroupSeq = LOOKUP_PARTICIPATION.ProductPartGroupSeq
                    AND COALESCE(PART4.DirectPolicyNumber, 'x') = COALESCE(LOOKUP_PARTICIPATION.DirectPolicyNumber,
                                                              'x')
                    AND ( PART4.BrokerInsurer = 'INSURER'
                          OR PART4.PolicySource = 'OPENBOX'
                        )
                    AND PART4.HasMinors = 'N'
        ) AS PartGroupTotalPercent,
        PARTICIPANT.part_ctry
FROM    [EDW_PREPROD].dbo.LOOKUP_PARTICIPATION AS LOOKUP_PARTICIPATION
        LEFT OUTER JOIN ( SELECT -- participant_group.PART_GROUP PART_GROUP ,
                                    PARTICIPANT.part_cd COLLATE Latin1_General_CI_AI [PART_CD2] ,
                                    PARTICIPANT.* ,
                                    MIN(PARTICIPANT.BE_ID) OVER ( PARTITION BY PARTICIPANT.PART_CD ) AS MaxBe_Id
                          FROM      [EDW_PREPROD].dbo.MAP_PARTICIPANT_EDW PARTICIPANT
                                  --LEFT OUTER JOIN [EDW_PREPROD].[dbo].[ATT_PART_EDW] PARTICIPANT_GROUP
                                  --  ON PARTICIPANT_GROUP.BE_ID = PARTICIPANT.BE_ID 
                        ) PARTICIPANT ON LOOKUP_PARTICIPATION.ParticipantNameCode = PARTICIPANT.PART_CD2
                                         AND PARTICIPANT.be_id = MaxBe_Id
        LEFT OUTER JOIN [EDW_Staging].[dbo].[MAP_PARTICIPANT_GROUPS] PARTICIPANT_GROUP ON PARTICIPANT_GROUP.PART_CD COLLATE SQL_Latin1_General_CP1_CI_AS = LOOKUP_PARTICIPATION.ParticipantNameCode
WHERE   1 = 1
        AND ( LOOKUP_PARTICIPATION.BrokerInsurer = 'INSURER'
              OR LOOKUP_PARTICIPATION.PolicySource = 'OPENBOX'
            )
        AND LOOKUP_PARTICIPATION.HasMinors = 'N'
GROUP BY PARTICIPANT.PART_NAME ,
        PARTICIPANT.PART_LEGAL_NM ,
        LOOKUP_PARTICIPATION.PolicyNumber ,
        LOOKUP_PARTICIPATION.DirectPolicyNumber ,
        LOOKUP_PARTICIPATION.ParticipantNameCode ,
 --     PARTICIPANT.PART_GROUP ,
        PARTICIPANT_GROUP.CONFORMED_NAME ,
        PARTICIPANT_GROUP.PART_AM_BEST ,
        PARTICIPANT_GROUP.PART_GROUP ,
        PARTICIPANT_GROUP.SECURITY_GROUP ,
        PARTICIPANT_GROUP.FINANCIAL_RATING_AMBEST ,
        PARTICIPANT_GROUP.FINANCIAL_RATING_SP ,
        LOOKUP_PARTICIPATION.ProductPartGroupSeq ,
        LEFT(LOOKUP_PARTICIPATION.PolicyMasterNumber
             + LOOKUP_PARTICIPATION.PolicyMasterSequence + '0'
             + CAST(LOOKUP_PARTICIPATION.ProductPartGroupSeq + 1 AS CHARACTER),
             11) ,
        LEFT(LOOKUP_PARTICIPATION.PolicyMasterNumber
             + LOOKUP_PARTICIPATION.PolicyMasterSequence, 11) ,
        EffectiveDate ,
        ExpiryDate,
        PARTICIPANT.part_ctry
HAVING  COALESCE(LOOKUP_PARTICIPATION.DirectPolicyNumber, 'x') = ( SELECT
                                                              MAX(COALESCE(DirectPolicyNumber,
                                                              'x'))
                                                              FROM
                                                              [EDW_PREPROD].dbo.LOOKUP_PARTICIPATION PART2
                                                              WHERE
                                                              PART2.PolicyNumber = LOOKUP_PARTICIPATION.PolicyNumber
                                                              )
UNION ALL
SELECT  REINSURERNAME ,
        REINSURERNAME ,
         --     PARTICIPANT.PART_GROUP ,
        PARTICIPANT_GROUP.CONFORMED_NAME ,
        PARTICIPANT_GROUP.PART_AM_BEST ,
        PARTICIPANT_GROUP.PART_GROUP ,
        PARTICIPANT_GROUP.SECURITY_GROUP ,
        PARTICIPANT_GROUP.FINANCIAL_RATING_AMBEST ,
        PARTICIPANT_GROUP.FINANCIAL_RATING_SP ,
        TREATYLAYERDESC ,
        NULL ,
        REINSURERID_EDW ,
        '1' ,
        1 ,
        '002' ,
        'x' ,
        'Plcy_sect_CD_NA' ,
        'MSTR_Plcy_CD_NA' ,
        '2001-01-01 00:00:00.000' ,
        '2050-12-31 00:00:00.000' ,
        '2001001' ,
        '2050012' ,
        100 ,
        shareofwhole * 100 ,
        shareofwhole * 100 ,
        100,
        PARTICIPANT.part_ctry
FROM    [EDW_PREPROD].dbo.LOOKUP_DRAGON_TREATY_PARTICIPANTS
        LEFT OUTER JOIN ( SELECT    PARTICIPANT_GROUP.PART_GROUP PART_GROUP ,
                                    Participant.PART_CD COLLATE Latin1_General_CI_AI [PART_CD2] ,
                                    Participant.* ,
                                    MIN(Participant.BE_ID) OVER ( PARTITION BY Participant.PART_CD ) AS MaxBe_Id
                          FROM      [EDW_PREPROD].dbo.MAP_PARTICIPANT_EDW Participant
                                    LEFT OUTER JOIN [EDW_PREPROD].[dbo].[ATT_PART_EDW] PARTICIPANT_GROUP ON PARTICIPANT_GROUP.BE_ID = Participant.BE_ID
                        ) PARTICIPANT ON REINSURERID_EDW = PARTICIPANT.PART_CD2
                                         AND PARTICIPANT.BE_ID = MaxBe_Id
        LEFT OUTER JOIN [EDW_Staging].[dbo].[MAP_PARTICIPANT_GROUPS] PARTICIPANT_GROUP ON PARTICIPANT_GROUP.PART_CD COLLATE SQL_Latin1_General_CP1_CI_AS = REINSURERID_EDW
        LEFT OUTER JOIN [EDW_PREPROD].dbo.LOOKUP_PARTICIPATION ON LOOKUP_PARTICIPATION.PolicyNumber COLLATE Latin1_General_CI_AI = TREATYNAME
WHERE   1 = 1
        AND LOOKUP_PARTICIPATION.PolicyNumber IS NULL;
