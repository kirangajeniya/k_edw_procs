
CREATE VIEW premium_hongkong.VW_Statistics
AS
    SELECT  A.styp AS StatTypeCode ,
            A.stypel AS [StatCodeLongDesc] ,
            A.stypes AS [StatCodeShortDesc] ,
            B.sval AS [StatValueCode] ,
            B.svald AS [StatValueShortDesc] ,
            B.slimit AS [ValueLimit] ,
            B.svalld AS [StatValueLongDesc] ,
            B.delcd
    FROM    premium_hongkong.xmm047 A
            JOIN premium_hongkong.xmm048 B ON A.styp = B.styp;

