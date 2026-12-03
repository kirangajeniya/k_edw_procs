	CREATE VIEW [dbo].[V_EDW_RISKMGT_KB] AS 
            SELECT  *
            --INTO    SRC_DRW_DB.dbo.V_EDW_RISKMGT_KB
            FROM    AW_SRC.darwin.MVD_POLICY_KB_MMLTC

