// SPDX-License-Identifier: MIT
pragma solidity 0.8.13;


interface IERC20 {
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    function totalSupply() external view returns (uint256);
    function balanceOf(address account) external view returns (uint256);
    function allowance(address owner, address spender) external view returns (uint256);
    function name() external view returns (string memory);
    function symbol() external view returns (string memory);
    function decimals() external view returns (uint8);
    function approve(address spender, uint256 amount) external returns (bool);
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
}

interface flashMinter {
    // flash implementation has to send back the amount of tokens minted
    function flash(uint256 _amount) external;
}

contract mToken is IERC20 {

    /*
        UwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwU
                         STORAGE
        UwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwU
    */

    // eip-20 storage
    string private _name;
    string private _symbol;
    uint8 private constant _decimals=18;
    uint256 private _totalSupply;
    mapping(address => uint256) public balances;
    mapping(address => mapping(address => uint256)) public allowances;
    
    // eip-2612 storage
    uint256 internal immutable INITIAL_CHAIN_ID;
    bytes32 internal immutable INITIAL_DOMAIN_SEPARATOR;
    mapping(address => uint256) public nonces;

    address[] public tokens;  // list of tokens merged
    uint256[] public ratio;  // token_id => ratio
    uint256 public nTokens;  // number of tokens
    uint256 public immutable maxSupply;
    bool public immutable flashMintEnabled;


    /*
        UwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwU
                        CONTRUCTOR
        UwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwU
    */

    constructor(
        address[] memory _tokens,
        uint256[] memory _ratio,  // in bps: 10% -> 1000
        uint256 _maxSupply,
        string memory name_,
        string memory symbol_,
        bool _flashMintEnabled
    ) {
        require(_tokens.length > 0, "length must be greater than 0");
        require(_tokens.length == _ratio.length, "lengths don't match");
        _name = name_;
        _symbol = symbol_;
        maxSupply = _maxSupply;
        ratio = _ratio;
        tokens = _tokens;
        nTokens = _tokens.length;
        flashMintEnabled = _flashMintEnabled;
        INITIAL_CHAIN_ID = block.chainid;
        INITIAL_DOMAIN_SEPARATOR = computeDomainSeparator();

        uint256 sum;
        for (uint256 i = 0; i < nTokens;) {sum += _ratio[i]; unchecked {i++;}}
        require(sum == 100*10**_decimals, "sum of ratios must be equal to 100*10**18");
    }


    /*
        UwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwU
                          EVENTS
        UwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwU
    */

    event FlashMint(address indexed user, uint256 amount);


    /*
        UwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwU
                      VIEW FUNCTIONS
        UwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwU
    */

    function totalSupply() public view returns (uint256) {return _totalSupply;}
    function name() public view returns (string memory) {return _name;}
    function symbol() public view returns (string memory) {return _symbol;}
    function decimals() public view returns (uint8) {return _decimals;}
    function balanceOf(address account) public view returns (uint256) {return balances[account];}
    function allowance(address owner, address spender) public view returns (uint256) {return allowances[owner][spender];}


    /*
        UwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwU
                     TRANSFER HELPERS
        UwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwU
    */

    function _safeApprove(
        address token,
        address to,
        uint256 value
    ) internal {
        (bool success, bytes memory data) = token.call(abi.encodeWithSelector(0x095ea7b3, to, value));
        require(success && (data.length == 0 || abi.decode(data, (bool))), 'approve failed');
    }

    function _safeTransfer(
        address token,
        address to,
        uint256 value
    ) internal {
        (bool success, bytes memory data) = token.call(abi.encodeWithSelector(0xa9059cbb, to, value));
        require(success && (data.length == 0 || abi.decode(data, (bool))), 'transfer failed');
    }

    function _safeTransferFrom(
        address token,
        address from,
        address to,
        uint256 value
    ) internal {
        (bool success, bytes memory data) = token.call(abi.encodeWithSelector(0x23b872dd, from, to, value));
        require(success && (data.length == 0 || abi.decode(data, (bool))), 'transferFrom failed');
    }


    /*
        UwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwU
                       ERC20 LOGIC
        UwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwU
    */
    
    function approve(address spender, uint256 amount) public returns (bool) {
        allowances[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount); return true;
    }

    function transfer(address to, uint256 amount) public returns (bool) {
        balances[msg.sender] -= amount;
        unchecked {balances[to] += amount;}
        emit Transfer(msg.sender, to, amount); return true;
    }

    function transferFrom(address from, address to, uint256 amount) public returns (bool) {
        uint256 allowed = allowances[from][msg.sender];
        if (allowed != type(uint256).max) allowances[from][msg.sender] = allowed - amount;
        balances[from] -= amount;
        unchecked {balances[to] += amount;}
        emit Transfer(from, to, amount); return true;
    }


    /*
        UwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwU
                      ERC2612 LOGIC
        UwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwU
    */

    function permit(
        address owner,
        address spender,
        uint256 value,
        uint256 deadline,
        uint8 v,
        bytes32 r,
        bytes32 s
    ) public virtual {
        require(deadline >= block.timestamp, "permit deadline expired");
        unchecked {
            address recoveredAddress = ecrecover(
                keccak256(abi.encodePacked(
                    "\x19\x01",
                    DOMAIN_SEPARATOR(),
                    keccak256(abi.encode(
                        keccak256("Permit(address owner,address spender,uint256 value,uint256 nonce,uint256 deadline)"),
                        owner, spender, value, nonces[owner]++, deadline)))),
                        v,r,s);
                        
            require(recoveredAddress != address(0) && recoveredAddress == owner, "invalid signer");
            allowances[recoveredAddress][spender] = value;
        }
        emit Approval(owner, spender, value);
    }

    function DOMAIN_SEPARATOR() public view virtual returns (bytes32) {
        return block.chainid == INITIAL_CHAIN_ID ? INITIAL_DOMAIN_SEPARATOR : computeDomainSeparator();
    }

    function computeDomainSeparator() internal view virtual returns (bytes32) {
        return keccak256(abi.encode(
            keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
            keccak256(bytes(_name)),
            keccak256("1"),
            block.chainid,
            address(this)));
    }

    /*
        UwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwU
                        MINT/BURN
        UwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwUUwU
    */
    
    function mint(uint256 amount) public {
        require(_totalSupply + amount <= maxSupply, "max supply exceeded");

        address token;
        uint256 value;
        uint8 decim;
        for (uint256 i = 0; i < nTokens;) {
            token = tokens[i];
            decim = IERC20(token).decimals();
            value = amount*(10**decim)/(10**18)*ratio[i]/10000;
            _safeTransferFrom(token, msg.sender, address(this), value);
            unchecked {i++;}
        }
        _totalSupply += amount;
        unchecked {balances[msg.sender] += amount;}
        emit Transfer(address(0), msg.sender, amount);
    }

    function flashMint(uint256 amount) public {
        require(flashMintEnabled, "flashMint is not enabled");
        require(_totalSupply + amount <= maxSupply, "max supply exceeded");
        _totalSupply += amount;
        balances[msg.sender] += amount;
        flashMinter(msg.sender).flash(amount);
        require(balances[msg.sender] >= amount, "not enought tokens redeemed");
        balances[msg.sender] -= amount;
        _totalSupply -= amount;
        emit FlashMint(msg.sender, amount);
    }

    function burn(uint256 amount) public {
        balances[msg.sender] -= amount;
        
        address token;
        uint256 value;
        uint8 decim;
        for (uint256 i = 0; i < nTokens;) {
            token = tokens[i];
            decim = IERC20(token).decimals();
            value = amount*(10**decim)/(10**18)*ratio[i]/10000;
            _safeApprove(token, msg.sender, value);
            _safeTransfer(token, msg.sender, value);
            unchecked {i++;}
        }
        unchecked {_totalSupply -= amount;}
        balances[msg.sender] -= amount;
        emit Transfer(msg.sender, address(0), amount);
    }
}
