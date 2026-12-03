
/*****************************************************************************
      **
      **          Date:       Author:       Description:
      **          ----------  ------------  ---------------------------------------
      **          10/21/15    Mohamamd Mahmood	Convert columns to Varchar 4000 from Varchar Max.
     
      ******************************************************************************/
CREATE VIEW [dbo].[VW_PARTICIPATION_COGNOS]
AS 
SELECT  Participant.PART_NAME COLLATE Latin1_General_CI_AI ParticipantName2 ,
        Participant.PART_LEGAL_NM COLLATE Latin1_General_CI_AI ParticipantLegalName ,
 --     PARTICIPANT.PART_GROUP ,
        participant_group.CONFORMED_NAME ,
        participant_group.PART_AM_BEST ,
        participant_group.PART_GROUP ,
        participant_group.SECURITY_GROUP ,
        participant_group.FINANCIAL_RATING_AMBEST ,
        participant_group.FINANCIAL_RATING_SP ,
        LOOKUP_PARTICIPATION.POLICYNUMBER  COLLATE Latin1_General_CI_AI [CEDED_PLCY_NBR2] ,
        LOOKUP_PARTICIPATION.DirectPolicyNumber COLLATE Latin1_General_CI_AI [DIRECT_PLCY_NBR2] ,
        LOOKUP_PARTICIPATION.PARTICIPANTNAMECODE COLLATE Latin1_General_CI_AI PARTICIPANTCODE2 ,
        LOOKUP_PARTICIPATION.ProductPartGroupSeq ,
        ( SELECT  COUNT(DISTINCT PART3.ProductPartGroupSeq)
          FROM    [EDW_PREPROD].DBO.LOOKUP_PARTICIPATION PART3
          WHERE   PART3.POLICYNUMBER = LOOKUP_PARTICIPATION.POLICYNUMBER
                  AND ( PART3.BrokerInsurer = 'INSURER'
                        OR PART3.PolicySource = 'OPENBOX'
                      )
                  AND PART3.HASMINORS = 'N' ) AS CountPartGroups ,
        ( SELECT  MAX(ProductPartGroupSeq)
          FROM    [EDW_PREPROD].DBO.LOOKUP_PARTICIPATION PART2
          WHERE   PART2.POLICYNUMBER = LOOKUP_PARTICIPATION.POLICYNUMBER
                  AND ( PART2.BrokerInsurer = 'INSURER'
                        OR PART2.PolicySource = 'OPENBOX'
                      )
                  AND PART2.HASMINORS = 'N' ) AS MaxProductPartGroupSeq ,
        ( SELECT  MAX(COALESCE(DirectPolicyNumber, 'x'))
          FROM    [EDW_PREPROD].DBO.LOOKUP_PARTICIPATION PART2
          WHERE   PART2.POLICYNUMBER = LOOKUP_PARTICIPATION.POLICYNUMBER
                  AND ( PART2.BrokerInsurer = 'INSURER'
                        OR PART2.PolicySource = 'OPENBOX'
                      )
                  AND PART2.HASMINORS = 'N' ) AS MaxDirectPolicyNumber ,
        LEFT(lookup_participation.PolicyMasterNumber
             + lookup_participation.PolicyMasterSequence + '0'
             + CAST(lookup_participation.ProductPartGroupSeq + 1 AS CHARACTER),
             11) Plcy_SECT_CD_ ,
        LEFT(lookup_participation.PolicyMasterNumber
             + lookup_participation.PolicyMasterSequence, 11) MSTR_Plcy_CD_ ,
        lookup_participation.EffectiveDate ,
        lookup_participation.ExpiryDate ,
        CAST(YEAR(lookup_participation.EffectiveDate) * 1000
        + MONTH(lookup_participation.EffectiveDate) AS CHAR(7)) EffSunPeriodStart ,
        CAST(YEAR(lookup_participation.ExpiryDate) * 1000
        + MONTH(lookup_participation.Expirydate) AS CHAR(7)) EffSunPeriodEnd ,
        MAX(LOOKUP_PARTICIPATION.TotalPercentExcludingAW) AS TotalPercentExcludingAW ,
        SUM(LOOKUP_PARTICIPATION.ParticipantPercentExcludingAW) AS ParticipantPercentExcludingAW ,
        SUM(LOOKUP_PARTICIPATION.ShareOfWholePct) AS ShareOfWholePct ,
        ( SELECT  SUM(COALESCE(part4.ShareOfWholePct, 0))
          FROM    [EDW_PREPROD].DBO.LOOKUP_PARTICIPATION PART4
          WHERE   PART4.POLICYNUMBER = LOOKUP_PARTICIPATION.POLICYNUMBER
                  AND part4.ProductPartGroupSeq = LOOKUP_PARTICIPATION.ProductPartGroupSeq
                  AND COALESCE(PART4.DirectPolicyNumber, 'x') = COALESCE(LOOKUP_PARTICIPATION.DirectPolicyNumber,
                                                              'x')
                  AND ( PART4.BrokerInsurer = 'INSURER'
                        OR PART4.PolicySource = 'OPENBOX'
                      )
                  AND PART4.HASMINORS = 'N' ) AS PartGroupTotalPercent
FROM    [EDW_PREPROD].DBO.LOOKUP_PARTICIPATION AS LOOKUP_PARTICIPATION
LEFT OUTER JOIN ( SELECT -- participant_group.PART_GROUP PART_GROUP ,
                          Participant.part_cd COLLATE Latin1_General_CI_AI [PART_CD2] ,
                          Participant.* ,
                          MIN(participant.BE_ID) OVER ( PARTITION BY participant.PART_CD ) AS MaxBe_Id
                  FROM    [EDW_PREPROD].DBO.MAP_PARTICIPANT_EDW Participant
                                  --LEFT OUTER JOIN [EDW_PREPROD].[dbo].[ATT_PART_EDW] PARTICIPANT_GROUP
                                  --  ON PARTICIPANT_GROUP.BE_ID = PARTICIPANT.BE_ID 
                  ) PARTICIPANT
        ON LOOKUP_PARTICIPATION.PARTICIPANTNAMECODE = PARTICIPANT.PART_CD2
           AND participant.be_id = MaxBe_ID
LEFT OUTER JOIN [EDW_STAGING].[dbo].[MAP_PARTICIPANT_GROUPS] PARTICIPANT_GROUP
        ON PARTICIPANT_GROUP.part_cd COLLATE SQL_Latin1_General_CP1_CI_AS = LOOKUP_PARTICIPATION.PARTICIPANTNAMECODE
WHERE   1 = 1
        AND ( LOOKUP_PARTICIPATION.BrokerInsurer = 'INSURER'
              OR LOOKUP_PARTICIPATION.PolicySource = 'OPENBOX'
            )
        AND LOOKUP_PARTICIPATION.HASMINORS = 'N'
GROUP BY Participant.PART_NAME ,
        Participant.PART_LEGAL_NM ,
        LOOKUP_PARTICIPATION.POLICYNUMBER ,
        LOOKUP_PARTICIPATION.DirectPolicyNumber ,
        LOOKUP_PARTICIPATION.PARTICIPANTNAMECODE ,
 --     PARTICIPANT.PART_GROUP ,
        participant_group.CONFORMED_NAME ,
        participant_group.PART_AM_BEST ,
        participant_group.PART_GROUP ,
        participant_group.SECURITY_GROUP ,
        participant_group.FINANCIAL_RATING_AMBEST ,
        participant_group.FINANCIAL_RATING_SP ,
        LOOKUP_PARTICIPATION.ProductPartGroupSeq ,
        LEFT(lookup_participation.PolicyMasterNumber
             + lookup_participation.PolicyMasterSequence + '0'
             + CAST(lookup_participation.ProductPartGroupSeq + 1 AS CHARACTER),
             11) ,
        LEFT(lookup_participation.PolicyMasterNumber
             + lookup_participation.PolicyMasterSequence, 11) ,
        EffectiveDate ,
        ExpiryDate
HAVING  COALESCE(LOOKUP_PARTICIPATION.DirectPolicyNumber, 'x') = ( SELECT
                                                              MAX(COALESCE(DirectPolicyNumber,
                                                              'x'))
                                                              FROM
                                                              [EDW_PREPROD].DBO.LOOKUP_PARTICIPATION PART2
                                                              WHERE
                                                              PART2.POLICYNUMBER = LOOKUP_PARTICIPATION.POLICYNUMBER )
UNION ALL
SELECT  REINSURERNAME ,
        REINSURERNAME ,
         --     PARTICIPANT.PART_GROUP ,
        participant_group.CONFORMED_NAME ,
        participant_group.PART_AM_BEST ,
        participant_group.PART_GROUP ,
        participant_group.SECURITY_GROUP ,
        participant_group.FINANCIAL_RATING_AMBEST ,
        participant_group.FINANCIAL_RATING_SP ,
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
        100
FROM    [EDW_PREPROD].DBO.LOOKUP_DRAGON_TREATY_PARTICIPANTS
LEFT OUTER JOIN ( SELECT  participant_group.PART_GROUP PART_GROUP ,
                          Participant.part_cd COLLATE Latin1_General_CI_AI [PART_CD2] ,
                          Participant.* ,
                          MIN(participant.BE_ID) OVER ( PARTITION BY participant.PART_CD ) AS MaxBe_Id
                  FROM    [EDW_PREPROD].DBO.MAP_PARTICIPANT_EDW Participant
                  LEFT OUTER JOIN [EDW_PREPROD].[dbo].[ATT_PART_EDW] PARTICIPANT_GROUP
                          ON PARTICIPANT_GROUP.BE_ID = PARTICIPANT.BE_ID ) PARTICIPANT
        ON REINSURERID_EDW = PARTICIPANT.PART_CD2
           AND participant.be_id = MaxBe_ID
LEFT OUTER JOIN [EDW_STAGING].[dbo].[MAP_PARTICIPANT_GROUPS] PARTICIPANT_GROUP
        ON PARTICIPANT_GROUP.part_cd COLLATE SQL_Latin1_General_CP1_CI_AS = REINSURERID_EDW
LEFT OUTER JOIN [EDW_PREPROD].DBO.LOOKUP_PARTICIPATION
        ON LOOKUP_PARTICIPATION.POLICYNUMBER COLLATE Latin1_General_CI_AI = TREATYNAME
WHERE   1 = 1
        AND LOOKUP_PARTICIPATION.POLICYNUMBER IS NULL
