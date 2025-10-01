// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "./ERC20Facet.sol";

contract TokenURIFacet {
    function tokenURI() external view returns (string memory) {
        ERC20Storage.Layout storage l = ERC20Storage.layout();
        string memory svg = '<svg xmlns="http://www.w3.org/2000/svg" width="200" height="200" viewBox="0 0 200 200">'
                           '<circle cx="100" cy="100" r="80" fill="#FF5733"/>'
                           '<text x="100" y="100" font-family="Arial" font-size="40" fill="white" text-anchor="middle" dy=".3em">AMB</text>'
                           '</svg>';
        string memory json = string(abi.encodePacked(
            '{"name":"', l.name, '",'
            '"symbol":"', l.symbol, '",'
            '"description":"Ambience token with on-chain SVG logo",'
            '"image":"data:image/svg+xml;base64,', Base64.encode(bytes(svg)), '"}'
        ));
        return string(abi.encodePacked("data:application/json;base64,", Base64.encode(bytes(json))));
    }
}

library Base64 {
    bytes internal constant TABLE = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";

    function encode(bytes memory data) internal pure returns (string memory) {
        if (data.length == 0) return "";
        uint256 len = data.length;
        uint256 encodedLen = 4 * ((len + 2) / 3);
        bytes memory result = new bytes(encodedLen);
        uint256 i = 0;
        uint256 j = 0;

        while (i < len) {
            uint256 a = i < len ? uint8(data[i]) : 0;
            i++;
            uint256 b = i < len ? uint8(data[i]) : 0;
            i++;
            uint256 c = i < len ? uint8(data[i]) : 0;
            i++;

            result[j] = TABLE[(a >> 2) & 63];
            j++;
            result[j] = TABLE[((a & 3) << 4) | (b >> 4)];
            j++;
            result[j] = i > len + 1 ? bytes1("=") : TABLE[((b & 15) << 2) | (c >> 6)];
            j++;
            result[j] = i > len ? bytes1("=") : TABLE[c & 63];
            j++;
        }

        return string(result);
    }
}